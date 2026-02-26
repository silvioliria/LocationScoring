import SwiftUI

/// A reusable card container with system background, rounded corners, and a subtle stroke.
/// Matches the Financials tile visual style: cornerRadius 16, light stroke, soft shadow.
public struct CardContainer<Content: View>: View {
    private let content: Content
    private let accentColor: Color

    /// - Parameters:
    ///   - accentColor: Optional tint used for the stroke and shadow. Pass `nil` to use a neutral grey.
    public init(accentColor: Color? = nil, @ViewBuilder content: () -> Content) {
        self.accentColor = accentColor ?? Color(.systemGray4)
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
                .padding(16)
        }
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.systemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(accentColor.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: accentColor.opacity(0.08), radius: 10, x: 0, y: 3)
    }
}

#if DEBUG
#Preview("CardContainer") {
    CardContainer {
        VStack(alignment: .leading, spacing: 8) {
            Text("Title").font(.headline)
            Text("Body text goes here.").font(.subheadline).foregroundColor(.secondary)
        }
    }
    .padding()
}
#endif
