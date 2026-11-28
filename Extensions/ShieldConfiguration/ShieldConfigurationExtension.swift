import FamilyControls
import ManagedSettings
import ManagedSettingsUI
import UIKit

/// Dawn Mist shield. Only the slots ShieldConfiguration supports: icon, title, subtitle, two buttons,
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
        let onAccent = UIColor(named: "OnAccent") ?? .white
        // Strict Mode (or bedtime window): no secondary button, so there is no skip.
        let strict = rule?.isStrict() ?? false
        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterial,
            backgroundColor: UIColor(named: "Canvas"),
            icon: UIImage(named: "ShieldIcon"),
            title: ShieldConfiguration.Label(text: String(localized: "shield.title"), color: .label),
            subtitle: ShieldConfiguration.Label(text: String(localized: "shield.subtitle"), color: .secondaryLabel),
            primaryButtonLabel: ShieldConfiguration.Label(text: String(localized: "shield.primary"), color: onAccent),
            primaryButtonBackgroundColor: accent,
            secondaryButtonLabel: strict ? nil : ShieldConfiguration.Label(text: String(localized: "shield.secondary"), color: accent)
        )
    }
}
