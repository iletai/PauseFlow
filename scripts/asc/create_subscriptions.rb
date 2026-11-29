#!/usr/bin/env ruby
# Create the auto-renewable subscriptions of an ASC app from the project's .storekit file.
# Idempotent: an existing group, subscription, price, availability, localization, introductory offer
# or review screenshot is left untouched. It never submits anything for review.
# Usage: bundle exec ruby scripts/asc/create_subscriptions.rb <asc_app_id> <env_bundle_id> <path/to/App.storekit> <review.png> [--dry-run]
# The .storekit file uses the Dev bundle id as prefix; product ids are rewritten for <env_bundle_id>.
require "base64"
require "digest"
require "faraday"
require "json"
require "spaceship"

dry_run = ARGV.delete("--dry-run")
app_id, bundle_id, storekit_path, image_path = ARGV
unless app_id && bundle_id && storekit_path && image_path && File.file?(storekit_path) && File.file?(image_path)
  abort "usage: #{$PROGRAM_NAME} <asc_app_id> <env_bundle_id> <path/to/App.storekit> <review.png> [--dry-run]"
end

env = File.read(File.expand_path("../../.env", __dir__)).scan(/^(ASC_[A-Z0-9_]+)=(.*)$/).to_h.transform_values { |v| v.delete('"') }
token = Spaceship::ConnectAPI::Token.create(
  key_id: env.fetch("ASC_KEY_ID"),
  issuer_id: env.fetch("ASC_ISSUER_ID"),
  key: Base64.decode64(env.fetch("ASC_KEY_CONTENT_BASE64"))
)

API = "https://api.appstoreconnect.apple.com"
conn = Faraday.new(API)

def call(conn, token, verb, path, body = nil)
  attempts = 0
  begin
    res = conn.run_request(verb, path, body && JSON.generate(body), "Authorization" => "Bearer #{token.text}", "Content-Type" => "application/json")
    [res.status, res.body.to_s.empty? ? {} : JSON.parse(res.body)]
  rescue Faraday::SSLError, Faraday::ConnectionFailed, Faraday::TimeoutError, JSON::ParserError
    attempts += 1
    raise if attempts >= 4
    sleep(1.5 * attempts)
    retry
  end
end

def pages(conn, token, path)
  rows = []
  while path
    status, json = call(conn, token, :get, path)
    abort "GET #{path} failed: #{status} #{json}" unless status == 200
    rows += json["data"] || []
    path = json.dig("links", "next")&.sub(API, "")
  end
  rows
end

PERIODS = { "P1W" => "ONE_WEEK", "P1M" => "ONE_MONTH", "P2M" => "TWO_MONTHS", "P3M" => "THREE_MONTHS",
            "P6M" => "SIX_MONTHS", "P1Y" => "ONE_YEAR" }.freeze
OFFER_DURATIONS = { "P3D" => "THREE_DAYS", "P1W" => "ONE_WEEK", "P2W" => "TWO_WEEKS", "P1M" => "ONE_MONTH",
                    "P2M" => "TWO_MONTHS", "P3M" => "THREE_MONTHS", "P6M" => "SIX_MONTHS", "P1Y" => "ONE_YEAR" }.freeze
locale = ->(l) { l.tr("_", "-") }

dev_prefix = "#{bundle_id.sub(/\.(dev|staging)\z/, '')}.dev."
storekit = JSON.parse(File.read(storekit_path))
group = storekit.fetch("subscriptionGroups").first
abort "no subscription group in #{storekit_path}" unless group
subs = group.fetch("subscriptions")
subs.each do |s|
  abort "#{s['productID']}: id must start with #{dev_prefix}" unless s["productID"].start_with?(dev_prefix)
  abort "#{s['productID']}: unsupported period #{s['recurringSubscriptionPeriod']}" unless PERIODS[s["recurringSubscriptionPeriod"]]
  s["localizations"].each do |l|
    abort "#{s['productID']} #{l['locale']}: name > 30 chars" if l["displayName"].length > 30
    abort "#{s['productID']} #{l['locale']}: description > 45 chars" if l["description"].to_s.length > 45
  end
end

# Group: reuse the app's group with the same reference name.
groups = pages(conn, token, "/v1/apps/#{app_id}/subscriptionGroups?limit=200")
existing_group = groups.find { |g| g.dig("attributes", "referenceName") == group["name"] }
if existing_group
  group_id = existing_group["id"]
  puts "group  exists #{group_id} #{group['name']}"
else
  puts "group  create #{group['name']}"
  unless dry_run
    status, json = call(conn, token, :post, "/v1/subscriptionGroups", {
      data: {
        type: "subscriptionGroups",
        attributes: { referenceName: group["name"] },
        relationships: { app: { data: { type: "apps", id: app_id } } }
      }
    })
    abort "create group failed: #{status} #{json}" unless status == 201
    group_id = json.dig("data", "id")
  end
end

if dry_run
  subs.each do |s|
    puts "sub    would create #{s['productID'].sub(dev_prefix, "#{bundle_id}.")}"
  end
  exit
end

# Group localizations (display name only; no description in ASC for a group).
unless dry_run
  existing = pages(conn, token, "/v1/subscriptionGroups/#{group_id}/subscriptionGroupLocalizations?limit=50").map { |l| l.dig("attributes", "locale") }
  group.fetch("localizations").each do |l|
    next if existing.include?(locale.call(l["locale"]))
    status, json = call(conn, token, :post, "/v1/subscriptionGroupLocalizations", {
      data: {
        type: "subscriptionGroupLocalizations",
        attributes: { name: l["displayName"], locale: locale.call(l["locale"]) },
        relationships: { subscriptionGroup: { data: { type: "subscriptionGroups", id: group_id } } }
      }
    })
    abort "create group localization #{l['locale']} failed: #{status} #{json}" unless status == 201
    puts "group  localization #{locale.call(l['locale'])}"
  end
end

# All 175 territories: a subscription with a missing territory stays MISSING_METADATA.
territories = pages(conn, token, "/v1/territories?limit=200").map { |t| { type: "territories", id: t["id"] } }
image = File.binread(image_path)

subs.each_with_index do |s, index|
  product_id = s["productID"].sub(dev_prefix, "#{bundle_id}.")
  existing = pages(conn, token, "/v1/subscriptionGroups/#{group_id}/subscriptions").find { |x| x.dig("attributes", "productId") == product_id }
  if existing
    sub_id = existing["id"]
    puts "sub    exists #{product_id} (#{sub_id})"
  else
    puts "sub    create #{product_id}"
    unless dry_run
      status, json = call(conn, token, :post, "/v1/subscriptions", {
        data: {
          type: "subscriptions",
          attributes: {
            name: s["referenceName"],
            productId: product_id,
            subscriptionPeriod: PERIODS.fetch(s["recurringSubscriptionPeriod"]),
            familySharable: s["familyShareable"] || false,
            groupLevel: s["groupNumber"] || index + 1
          },
          relationships: { group: { data: { type: "subscriptionGroups", id: group_id } } }
        }
      })
      abort "create subscription #{product_id} failed: #{status} #{json}" unless status == 201
      sub_id = json.dig("data", "id")
    end
  end
  next if dry_run

  status, plans = call(conn, token, :get, "/v1/subscriptions/#{sub_id}/planAvailabilities")
  plan = (plans["data"] || []).find { |p| p.dig("attributes", "planType") == "UPFRONT" } || (plans["data"] || []).first
  want_terr = territories.map { |t| t[:id] }
  if plan
    have_terr = pages(conn, token, "/v1/subscriptionPlanAvailabilities/#{plan['id']}/availableTerritories?limit=200").map { |t| t["id"] }
    if have_terr.sort == want_terr.sort
      puts "  avail exists (#{have_terr.size})"
    else
      status, json = call(conn, token, :patch, "/v1/subscriptionPlanAvailabilities/#{plan['id']}", {
        data: {
          type: "subscriptionPlanAvailabilities",
          id: plan["id"],
          relationships: { availableTerritories: { data: territories } }
        }
      })
      abort "availability #{product_id} failed: #{status} #{json}" unless status == 200
      puts "  avail updated (#{territories.size} territories)"
    end
  else
    status, json = call(conn, token, :post, "/v1/subscriptionPlanAvailabilities", {
      data: {
        type: "subscriptionPlanAvailabilities",
        attributes: { planType: "UPFRONT", availableInNewTerritories: true },
        relationships: {
          subscription: { data: { type: "subscriptions", id: sub_id } },
          availableTerritories: { data: territories }
        }
      }
    })
    abort "availability #{product_id} failed: #{status} #{json}" unless status == 201
    puts "  avail all #{territories.size} territories"
  end

  prices = pages(conn, token, "/v1/subscriptions/#{sub_id}/prices?limit=200&include=territory")
  priced_territories = prices.filter_map { |p| p.dig("relationships", "territory", "data", "id") }
  missing_price_territories = want_terr - priced_territories
  if missing_price_territories.empty?
    puts "  prices exist (#{priced_territories.size})"
  else
    point = pages(conn, token, "/v1/subscriptions/#{sub_id}/pricePoints?filter%5Bterritory%5D=USA&limit=200")
            .find { |p| (p.dig("attributes", "customerPrice").to_f - s["displayPrice"].to_f).abs < 0.001 }
    abort "no USA price point #{s['displayPrice']} for #{product_id}" unless point
    eq_points = pages(conn, token, "/v1/subscriptionPricePoints/#{point['id']}/equalizations?limit=200&include=territory")
    point_by_territory = { "USA" => point["id"] }
    eq_points.each do |ep|
      tid = ep.dig("relationships", "territory", "data", "id")
      point_by_territory[tid] = ep["id"] if tid
    end
    created_prices = 0
    missing_price_territories.each do |tid|
      pp_id = point_by_territory[tid]
      next unless pp_id
      status, json = call(conn, token, :post, "/v1/subscriptionPrices", {
        data: {
          type: "subscriptionPrices",
          relationships: {
            subscription: { data: { type: "subscriptions", id: sub_id } },
            subscriptionPricePoint: { data: { type: "subscriptionPricePoints", id: pp_id } }
          }
        }
      })
      abort "price #{product_id} #{tid} failed: #{status} #{json}" unless status == 201 || status == 409
      created_prices += 1
    end
    puts "  prices +#{created_prices} ($#{s['displayPrice']} USD equalized)"
  end

  existing_locales = pages(conn, token, "/v1/subscriptions/#{sub_id}/subscriptionLocalizations?limit=50").map { |l| l.dig("attributes", "locale") }
  s["localizations"].each do |l|
    next if existing_locales.include?(locale.call(l["locale"]))
    status, json = call(conn, token, :post, "/v1/subscriptionLocalizations", {
      data: {
        type: "subscriptionLocalizations",
        attributes: { name: l["displayName"], description: l["description"], locale: locale.call(l["locale"]) },
        relationships: { subscription: { data: { type: "subscriptions", id: sub_id } } }
      }
    })
    abort "localization #{product_id} #{l['locale']} failed: #{status} #{json}" unless status == 201
    puts "  localization #{locale.call(l['locale'])}"
  end

  offer = s["introductoryOffer"]
  if offer
    existing_territories = pages(conn, token, "/v1/subscriptions/#{sub_id}/introductoryOffers?limit=200&include=territory")
                           .map { |o| o.dig("relationships", "territory", "data", "id") }.compact
    missing = territories.map { |t| t[:id] } - existing_territories
    if missing.empty?
      puts "  intro exists"
    else
      missing.each do |territory_id|
        status, json = call(conn, token, :post, "/v1/subscriptionIntroductoryOffers", {
          data: {
            type: "subscriptionIntroductoryOffers",
            attributes: {
              duration: OFFER_DURATIONS.fetch(offer["subscriptionPeriod"]),
              offerMode: offer["paymentMode"] == "free" ? "FREE_TRIAL" : "PAY_AS_YOU_GO",
              numberOfPeriods: offer["numberOfPeriods"] || 1
            },
            relationships: {
              subscription: { data: { type: "subscriptions", id: sub_id } },
              territory: { data: { type: "territories", id: territory_id } }
            }
          }
        })
        abort "intro offer #{product_id} #{territory_id} failed: #{status} #{json}" unless status == 201
      end
      puts "  intro #{offer['paymentMode']} #{offer['subscriptionPeriod']} (#{missing.size} territories)"
    end
  end

  status, screenshot = call(conn, token, :get, "/v1/subscriptions/#{sub_id}/appStoreReviewScreenshot")
  if status == 200 && screenshot["data"]
    puts "  screenshot exists"
  else
    status, reserved = call(conn, token, :post, "/v1/subscriptionAppStoreReviewScreenshots", {
      data: {
        type: "subscriptionAppStoreReviewScreenshots",
        attributes: { fileName: File.basename(image_path), fileSize: image.bytesize },
        relationships: { subscription: { data: { type: "subscriptions", id: sub_id } } }
      }
    })
    abort "reserve screenshot #{product_id} failed: #{status} #{reserved}" unless status == 201
    shot_id = reserved.dig("data", "id")
    reserved.dig("data", "attributes", "uploadOperations").each do |op|
      headers = op["requestHeaders"].to_h { |h| [h["name"], h["value"]] }
      chunk = image.byteslice(op["offset"], op["length"])
      res = Faraday.new.run_request(op["method"].downcase.to_sym, op["url"], chunk, headers)
      abort "upload screenshot #{product_id} failed: #{res.status}" unless res.status.between?(200, 299)
    end
    status, committed = call(conn, token, :patch, "/v1/subscriptionAppStoreReviewScreenshots/#{shot_id}", {
      data: {
        type: "subscriptionAppStoreReviewScreenshots",
        id: shot_id,
        attributes: { uploaded: true, sourceFileChecksum: Digest::MD5.hexdigest(image) }
      }
    })
    abort "commit screenshot #{product_id} failed: #{status} #{committed}" unless status == 200
    puts "  screenshot uploaded (#{committed.dig('data', 'attributes', 'assetDeliveryState', 'state')})"
  end
end

puts "group_id #{group_id}"
