import SwiftUI

// MARK: - Newton Design System

/// Typography system for Newton Wallet
/// Uses Stack Sans Headline from Google Fonts
struct NewtonTypography {
    // Primary font family - Stack Sans Headline
    // Download from: https://fonts.google.com/specimen/Stack+Sans+Headline
    static let fontName = "StackSansHeadline"
    static let monoFontName = "StackSansHeadline" // Use same font for consistency

    // Font sizes
    static let largeTitle: CGFloat = 48
    static let title1: CGFloat = 36
    static let title2: CGFloat = 28
    static let title3: CGFloat = 22
    static let headline: CGFloat = 18
    static let body: CGFloat = 16
    static let callout: CGFloat = 15
    static let subheadline: CGFloat = 14
    static let footnote: CGFloat = 13
    static let caption1: CGFloat = 12
    static let caption2: CGFloat = 11

    // Custom font helpers
    static func custom(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        // Stack Sans Headline supports: Regular (400), Medium (500), SemiBold (600), Bold (700), ExtraBold (800), Black (900)
        let weightName: String = {
            switch weight {
            case .ultraLight, .thin, .light: return "Regular"
            case .regular: return "Regular"
            case .medium: return "Medium"
            case .semibold: return "SemiBold"
            case .bold: return "Bold"
            case .heavy: return "ExtraBold"
            case .black: return "Black"
            default: return "Regular"
            }
        }()

        return .custom("\(fontName)-\(weightName)", size: size)
    }

    // Technical data font (monospace style)
    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        // Stack Sans Headline is geometric, works well for numbers
        custom(size, weight: weight)
    }

    // Display fonts
    static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        custom(size, weight: weight)
    }
}

/// Color system for Newton Wallet
struct NewtonColors {
    // Primary colors
    static let primary = Color(hex: "#00D9FF") // Cyan/Electric Blue
    static let secondary = Color(hex: "#7C3AED") // Purple
    static let accent = Color(hex: "#10B981") // Green
    static let warning = Color(hex: "#F59E0B") // Orange
    static let danger = Color(hex: "#EF4444") // Red

    // Backgrounds
    static let background = Color(nsColor: .windowBackgroundColor)
    static let surface = Color(nsColor: .controlBackgroundColor)
    static let surfaceSecondary = Color(nsColor: .controlBackgroundColor).opacity(0.5)

    // Text colors
    static let textPrimary = Color.primary
    static let textSecondary = Color.secondary
    static let textTertiary = Color(nsColor: .tertiaryLabelColor)

    // Technical colors
    static let hashColor = Color(hex: "#34D399")
    static let blockColor = Color(hex: "#60A5FA")
    static let txColor = Color(hex: "#A78BFA")
    static let networkColor = Color(hex: "#F472B6")

    // Gradients
    static let primaryGradient = LinearGradient(
        colors: [primary, secondary],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let successGradient = LinearGradient(
        colors: [accent, Color(hex: "#059669")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let miningGradient = LinearGradient(
        colors: [Color(hex: "#F59E0B"), Color(hex: "#EF4444")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

/// Spacing system
struct NewtonSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 48
}

/// Corner radius system
struct NewtonRadius {
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 20
    static let full: CGFloat = 9999
}

// MARK: - Reusable Components

/// Technical data card with label and value
struct TechnicalDataRow: View {
    let label: String
    let value: String
    let icon: String?
    let color: Color

    init(label: String, value: String, icon: String? = nil, color: Color = NewtonColors.primary) {
        self.label = label
        self.value = value
        self.icon = icon
        self.color = color
    }

    var body: some View {
        HStack(spacing: NewtonSpacing.md) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(color.gradient)
                    .frame(width: 24)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .medium))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)

                Text(value)
                    .font(NewtonTypography.mono(NewtonTypography.body, weight: .semibold))
                    .foregroundStyle(color)
            }

            Spacer()
        }
        .padding(NewtonSpacing.md)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.md))
    }
}

/// Stat card with large number display
struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String?
    let icon: String
    let color: Color
    let trend: Double?

    init(title: String, value: String, subtitle: String? = nil, icon: String, color: Color, trend: Double? = nil) {
        self.title = title
        self.value = value
        self.subtitle = subtitle
        self.icon = icon
        self.color = color
        self.trend = trend
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NewtonSpacing.md) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(color.gradient)

                Spacer()

                if let trend = trend {
                    HStack(spacing: 4) {
                        Image(systemName: trend >= 0 ? "arrow.up.right" : "arrow.down.right")
                            .font(.system(size: 10, weight: .bold))
                        Text(String(format: "%.1f%%", abs(trend)))
                            .font(NewtonTypography.mono(NewtonTypography.caption2, weight: .bold))
                    }
                    .foregroundStyle(trend >= 0 ? NewtonColors.accent : NewtonColors.danger)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(
                        (trend >= 0 ? NewtonColors.accent : NewtonColors.danger).opacity(0.1),
                        in: RoundedRectangle(cornerRadius: 4)
                    )
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(NewtonTypography.display(NewtonTypography.title1, weight: .bold))
                    .foregroundStyle(color)

                Text(title)
                    .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .medium))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)

                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(NewtonTypography.mono(NewtonTypography.caption2))
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(NewtonSpacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: NewtonRadius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: NewtonRadius.lg)
                .stroke(color.opacity(0.2), lineWidth: 1)
        )
    }
}

/// Section header with icon
struct SectionHeader: View {
    let title: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: NewtonSpacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(color.gradient)

            Text(title)
                .font(NewtonTypography.display(NewtonTypography.title3, weight: .bold))
                .foregroundStyle(color)

            Spacer()
        }
    }
}

/// Progress bar with label
struct ProgressBarView: View {
    let label: String
    let progress: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .medium))
                    .foregroundStyle(.secondary)

                Spacer()

                Text("\(Int(progress * 100))%")
                    .font(NewtonTypography.mono(NewtonTypography.caption1, weight: .bold))
                    .foregroundStyle(color)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: NewtonRadius.sm)
                        .fill(Color.secondary.opacity(0.2))

                    RoundedRectangle(cornerRadius: NewtonRadius.sm)
                        .fill(color.gradient)
                        .frame(width: geometry.size.width * progress)
                }
            }
            .frame(height: 8)
        }
    }
}

/// Branded empty state with Newton logo
struct NewtonEmptyState: View {
    let icon: String?
    let title: String
    let message: String
    let showLogo: Bool

    init(icon: String? = nil, title: String, message: String, showLogo: Bool = true) {
        self.icon = icon
        self.title = title
        self.message = message
        self.showLogo = showLogo
    }

    var body: some View {
        VStack(spacing: NewtonSpacing.lg) {
            if showLogo {
                Image("B09DD901-D7BB-4BFD-B1E7-CD9C1386252F")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 80, height: 80)
                    .opacity(0.5)
            }

            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 48, weight: .light))
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: NewtonSpacing.sm) {
                Text(title)
                    .font(NewtonTypography.custom(NewtonTypography.title3, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(message)
                    .font(NewtonTypography.custom(NewtonTypography.callout))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(NewtonSpacing.xl)
    }
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
