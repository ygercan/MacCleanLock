import SwiftUI

/// Shared signature accent and visual tokens for the `ygercan/Mac*` utility family.
enum MacSignatureStyle {
    static let accent = Color.cyan
}

private struct AdaptiveCardSurfaceModifier: ViewModifier {
    let tint: Color
    let fillOpacity: Double
    let strokeOpacity: Double

    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            let shape = ConcentricRectangle(corners: .concentric(minimum: .fixed(10)), isUniform: true)
            content
                .background(
                    shape.fill(tint.opacity(fillOpacity))
                )
                .overlay(
                    shape.strokeBorder(tint.opacity(strokeOpacity), lineWidth: 0.5)
                )
        } else {
            let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
            content
                .background(
                    shape.fill(tint.opacity(fillOpacity))
                )
                .overlay(
                    shape.strokeBorder(tint.opacity(strokeOpacity), lineWidth: 0.5)
                )
        }
    }
}

private struct AdaptivePrimaryButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.buttonStyle(.glassProminent)
        } else {
            content.buttonStyle(.borderedProminent)
        }
    }
}

private struct AdaptiveSecondaryButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.buttonStyle(.glass)
        } else {
            content.buttonStyle(.bordered)
        }
    }
}

extension View {
    func adaptiveCardSurface(
        tint: Color = .secondary,
        fillOpacity: Double = 0.10,
        strokeOpacity: Double = 0.16
    ) -> some View {
        modifier(AdaptiveCardSurfaceModifier(
            tint: tint,
            fillOpacity: fillOpacity,
            strokeOpacity: strokeOpacity
        ))
    }

    func adaptivePrimaryButtonStyle() -> some View {
        modifier(AdaptivePrimaryButtonModifier())
    }

    func adaptiveSecondaryButtonStyle() -> some View {
        modifier(AdaptiveSecondaryButtonModifier())
    }
}
