#!/bin/bash
# Turn the raw simulator captures in fastlane/screenshots/<locale>/raw/ into store-ready
# marketing images in fastlane/screenshots/<locale>/ (device frame + Dawn Mist gradient + caption).
# Raw files come from `bundle exec fastlane screenshots capture:true upload:false --env prod`.
set -euo pipefail
cd "$(dirname "$0")/../.."

compose() {
  local locale="$1" file="$2" gradient="$3" title="$4" subtitle="$5"
  python3 scripts/compose_screenshot.py \
    --screenshot "fastlane/screenshots/$locale/raw/$file" \
    --gradient-custom "$gradient" \
    --title "$title" \
    --subtitle "$subtitle" \
    --device iphone-17-pro \
    --output "fastlane/screenshots/$locale/$file"
}

# Dawn Mist: misty canvas for the calm screens, deep forest for the paywall.
LIGHT="#EAF1F2,#DCE9E7,#C9DCD4"
DEEP="#14302B,#0E211F,#0A1717"

for locale in vi en-US; do
  mkdir -p "fastlane/screenshots/$locale"
  if [ "$locale" = "vi" ]; then
    compose "$locale" 01-home.png     "$LIGHT" "Tạm dừng. Thở. Rồi tiếp tục." "Ngắt lướt vô thức trong 10 giây"
    compose "$locale" 02-paywall.png  "$DEEP"  "Mở khoá PauseFlow Pro"        "Theo tuần, theo năm hoặc trọn đời"
    compose "$locale" 03-settings.png "$LIGHT" "Tinh chỉnh theo bạn"          "Giao diện, nhắc nhở và riêng tư"
    compose "$locale" 04-help.png     "$LIGHT" "Câu hỏi thường gặp"           "Mọi thứ bạn cần biết"
  else
    compose "$locale" 01-home.png     "$LIGHT" "Pause. Breathe. Carry on."    "Stop doomscrolling in 10 seconds"
    compose "$locale" 02-paywall.png  "$DEEP"  "Unlock PauseFlow Pro"         "Weekly, yearly, or lifetime"
    compose "$locale" 03-settings.png "$LIGHT" "Make it yours"                "Appearance, reminders, privacy"
    compose "$locale" 04-help.png     "$LIGHT" "Questions answered"           "Everything you need to know"
  fi
done
