import FamilyControls
import ManagedSettings
import ManagedSettingsUI
import UIKit

/// Duet shield (paper canvas, ink button). Only the slots ShieldConfiguration supports: icon, title, subtitle, two buttons,
/// primary button colour, blur style and background colour.
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        configuration(for: application.token.flatMap { token in ShieldPlanStore().rules.first { $0.contains(application: token) } })
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        configuration(for: application.token.flatMap { token in ShieldPlanStore().rules.first { $0.contains(application: token) } })
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        configuration(for: webDomain.token.flatMap { token in ShieldPlanStore().rules.first { $0.contains(webDomain: token) } })
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        configuration(for: webDomain.token.flatMap { token in ShieldPlanStore().rules.first { $0.contains(webDomain: token) } })
    }

    private func configuration(for rule: PlannedRule?) -> ShieldConfiguration {
        let accent = UIColor(named: "Sage") ?? .systemGreen
        let ink = UIColor(named: "Ink") ?? .label
        let ink2 = UIColor(named: "Ink2") ?? .secondaryLabel
        let cta = UIColor(named: "Cta") ?? .label
        let onCta = UIColor(named: "OnCta") ?? .systemBackground
        // Strict Mode (or bedtime window): no secondary button, so there is no skip.
        let strict = rule?.isStrict() ?? false
        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterial,
            backgroundColor: UIColor(named: "Canvas"),
            icon: UIImage(named: "ShieldIcon"),
            title: ShieldConfiguration.Label(text: String(localized: "shield.title"), color: ink),
            subtitle: ShieldConfiguration.Label(text: String(localized: "shield.subtitle"), color: ink2),
            primaryButtonLabel: ShieldConfiguration.Label(text: String(localized: "shield.primary"), color: onCta),
            primaryButtonBackgroundColor: cta,
            secondaryButtonLabel: strict ? nil : ShieldConfiguration.Label(text: String(localized: "shield.secondary"), color: accent)
        )
    }
}
