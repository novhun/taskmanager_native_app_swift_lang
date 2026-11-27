import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

enum AppTheme: String, CaseIterable, Identifiable {
    case system
    case light
    case dark
    case glass

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .system: "theme_auto"
        case .light: "theme_light"
        case .dark: "theme_dark"
        case .glass: "theme_glass"
        }
    }

    var symbolName: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max.fill"
        case .dark: "moon.stars.fill"
        case .glass: "sparkles.rectangle.stack.fill"
        }
    }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        case .glass: .dark
        }
    }

    var isGlass: Bool {
        self == .glass
    }
}

enum AppTextDensity: String, CaseIterable, Identifiable {
    case compact
    case standard
    case comfortable

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .compact: "text_compact"
        case .standard: "text_standard"
        case .comfortable: "text_comfortable"
        }
    }

    var scaleDelta: CGFloat {
        switch self {
        case .compact: -1.5
        case .standard: 0
        case .comfortable: 2.0
        }
    }
}

enum AppFonts {
    static func taskTitle(_ density: AppTextDensity) -> Font {
        #if os(iOS)
        return .system(size: 15 + density.scaleDelta, weight: .medium)
        #else
        return .system(size: 14.5 + density.scaleDelta, weight: .medium)
        #endif
    }

    static func taskNotes(_ density: AppTextDensity) -> Font {
        #if os(iOS)
        return .system(size: 12.5 + density.scaleDelta, weight: .regular)
        #else
        return .system(size: 12.5 + density.scaleDelta, weight: .regular)
        #endif
    }

    static func detailTitle(_ density: AppTextDensity) -> Font {
        #if os(iOS)
        return .system(size: 17 + density.scaleDelta, weight: .semibold)
        #else
        return .system(size: 18 + density.scaleDelta, weight: .semibold)
        #endif
    }

    static func sectionHeader(_ density: AppTextDensity) -> Font {
        #if os(iOS)
        return .system(size: 15 + density.scaleDelta, weight: .bold)
        #else
        return .system(size: 16 + density.scaleDelta, weight: .bold)
        #endif
    }

    static func smartTileCount(_ density: AppTextDensity) -> Font {
        #if os(iOS)
        return .system(size: 17 + density.scaleDelta, weight: .bold)
        #else
        return .system(size: 18 + density.scaleDelta, weight: .bold)
        #endif
    }

    static func smartTileTitle(_ density: AppTextDensity) -> Font {
        #if os(iOS)
        return .system(size: 12.5 + density.scaleDelta, weight: .semibold)
        #else
        return .system(size: 13 + density.scaleDelta, weight: .semibold)
        #endif
    }

    static func pill(_ density: AppTextDensity) -> Font {
        #if os(iOS)
        return .system(size: 11 + max(-1, density.scaleDelta * 0.5), weight: .medium)
        #else
        return .system(size: 11.5 + max(-1, density.scaleDelta * 0.5), weight: .medium)
        #endif
    }

    static func body(_ density: AppTextDensity) -> Font {
        #if os(iOS)
        return .system(size: 14.5 + density.scaleDelta, weight: .regular)
        #else
        return .system(size: 14 + density.scaleDelta, weight: .regular)
        #endif
    }

    static func caption(_ density: AppTextDensity) -> Font {
        #if os(iOS)
        return .system(size: 12 + max(-1, density.scaleDelta * 0.5), weight: .medium)
        #else
        return .system(size: 12 + max(-1, density.scaleDelta * 0.5), weight: .medium)
        #endif
    }
}

enum ThemePalette {
    static func canvasBackground(for theme: AppTheme, colorScheme: ColorScheme) -> Color {
        switch theme {
        case .light:
            #if canImport(UIKit)
            return Color(uiColor: .systemGroupedBackground)
            #elseif canImport(AppKit)
            return Color(red: 0.95, green: 0.96, blue: 0.98)
            #else
            return Color(red: 0.95, green: 0.96, blue: 0.98)
            #endif
        case .dark:
            #if canImport(UIKit)
            return Color(uiColor: .systemGroupedBackground)
            #elseif canImport(AppKit)
            return Color(red: 0.08, green: 0.09, blue: 0.12)
            #else
            return Color(red: 0.08, green: 0.09, blue: 0.12)
            #endif
        case .system:
            #if canImport(UIKit)
            return Color(uiColor: .systemGroupedBackground)
            #elseif canImport(AppKit)
            return colorScheme == .dark
                ? Color(red: 0.09, green: 0.10, blue: 0.13)
                : Color(red: 0.95, green: 0.96, blue: 0.98)
            #else
            return Color.clear
            #endif
        case .glass:
            return Color(red: 0.05, green: 0.08, blue: 0.16)
        }
    }

    static func cardFill(for theme: AppTheme, colorScheme: ColorScheme) -> Color {
        switch theme {
        case .light:
            return .white
        case .dark:
            return Color(red: 0.13, green: 0.15, blue: 0.20)
        case .system:
            #if canImport(UIKit)
            return Color(uiColor: .secondarySystemGroupedBackground)
            #else
            return colorScheme == .dark
                ? Color(red: 0.14, green: 0.16, blue: 0.21)
                : .white
            #endif
        case .glass:
            return Color.white.opacity(0.08)
        }
    }

    static func cardStroke(for theme: AppTheme, colorScheme: ColorScheme) -> Color {
        switch theme {
        case .light:
            return Color.black.opacity(0.06)
        case .dark:
            return Color.white.opacity(0.09)
        case .system:
            return colorScheme == .dark
                ? Color.white.opacity(0.09)
                : Color.black.opacity(0.06)
        case .glass:
            return Color.white.opacity(0.22)
        }
    }
}

struct ThemeBackdropView: View {
    let theme: AppTheme
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            ThemePalette.canvasBackground(for: theme, colorScheme: colorScheme)
                .ignoresSafeArea()

            if theme == .glass {
                GeometryReader { proxy in
                    let w = proxy.size.width
                    let h = proxy.size.height

                    ZStack {
                        LinearGradient(
                            colors: [
                                Color(red: 0.06, green: 0.10, blue: 0.22),
                                Color(red: 0.05, green: 0.16, blue: 0.28),
                                Color(red: 0.09, green: 0.07, blue: 0.22)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )

                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color.cyan.opacity(0.45), Color.clear],
                                    center: .center,
                                    startRadius: 10,
                                    endRadius: max(w, h) * 0.45
                                )
                            )
                            .frame(width: max(w, h) * 0.8, height: max(w, h) * 0.8)
                            .offset(x: -w * 0.25, y: -h * 0.28)
                            .blur(radius: 40)

                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color.indigo.opacity(0.50), Color.clear],
                                    center: .center,
                                    startRadius: 10,
                                    endRadius: max(w, h) * 0.5
                                )
                            )
                            .frame(width: max(w, h) * 0.85, height: max(w, h) * 0.85)
                            .offset(x: w * 0.28, y: h * 0.18)
                            .blur(radius: 50)

                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color.blue.opacity(0.35), Color.clear],
                                    center: .center,
                                    startRadius: 10,
                                    endRadius: max(w, h) * 0.4
                                )
                            )
                            .frame(width: max(w, h) * 0.7, height: max(w, h) * 0.7)
                            .offset(x: -w * 0.15, y: h * 0.35)
                            .blur(radius: 45)
                    }
                    .ignoresSafeArea()
                }
            }
        }
    }
}

struct AdaptiveGlassContainer<Content: View>: View {
    let theme: AppTheme
    let spacing: CGFloat
    @ViewBuilder let content: () -> Content

    init(theme: AppTheme, spacing: CGFloat = 12, @ViewBuilder content: @escaping () -> Content) {
        self.theme = theme
        self.spacing = spacing
        self.content = content
    }

    var body: some View {
        #if !os(visionOS)
        if theme.isGlass {
            GlassEffectContainer(spacing: spacing) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }
}

extension View {
    @ViewBuilder
    func themedCard(
        theme: AppTheme,
        colorScheme: ColorScheme,
        cornerRadius: CGFloat = 16,
        tint: Color? = nil,
        interactive: Bool = false
    ) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if theme.isGlass {
            #if !os(visionOS)
            let baseGlass: Glass = tint != nil ? .regular.tint(tint) : .regular
            let configuredGlass = interactive ? baseGlass.interactive() : baseGlass
            self
                .glassEffect(configuredGlass, in: shape)
            #else
            self
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(Color.white.opacity(0.2), lineWidth: 1))
            #endif
        } else {
            self
                .background(ThemePalette.cardFill(for: theme, colorScheme: colorScheme), in: shape)
                .overlay(
                    shape.stroke(ThemePalette.cardStroke(for: theme, colorScheme: colorScheme), lineWidth: 1)
                )
        }
    }

    @ViewBuilder
    func themedCapsule(
        theme: AppTheme,
        colorScheme: ColorScheme,
        tint: Color? = nil,
        interactive: Bool = true
    ) -> some View {
        let shape = Capsule()
        if theme.isGlass {
            #if !os(visionOS)
            let baseGlass: Glass = tint != nil ? .regular.tint(tint) : .regular
            let configuredGlass = interactive ? baseGlass.interactive() : baseGlass
            self
                .glassEffect(configuredGlass, in: shape)
            #else
            self
                .background(.ultraThinMaterial, in: shape)
            #endif
        } else {
            self
                .background(
                    (tint?.opacity(0.14) ?? ThemePalette.cardFill(for: theme, colorScheme: colorScheme)),
                    in: shape
                )
                .overlay(
                    shape.stroke(
                        tint?.opacity(0.25) ?? ThemePalette.cardStroke(for: theme, colorScheme: colorScheme),
                        lineWidth: 1
                    )
                )
        }
    }

    @ViewBuilder
    func themedActionButtonStyle(theme: AppTheme, prominent: Bool = false) -> some View {
        #if !os(visionOS)
        if theme.isGlass {
            if prominent {
                self.buttonStyle(.glassProminent)
            } else {
                self.buttonStyle(.glass)
            }
        } else {
            if prominent {
                self.buttonStyle(.borderedProminent)
            } else {
                self.buttonStyle(.bordered)
            }
        }
        #else
        if prominent {
            self.buttonStyle(.borderedProminent)
        } else {
            self.buttonStyle(.bordered)
        }
        #endif
    }
}
