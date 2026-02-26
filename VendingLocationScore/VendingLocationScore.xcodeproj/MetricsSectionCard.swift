import SwiftUI

/// A section card that matches the Financials tile design:
/// gradient icon badge, white card body, accent-tinted stroke and shadow.
struct MetricsSectionCard<Content: View>: View {
    let title: String
    let icon: String
    let iconColor: Color
    let content: Content

    init(title: String, icon: String, iconColor: Color, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.iconColor = iconColor
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Section header — gradient badge + title
            HStack(spacing: 10) {
                ZStack {
                    LinearGradient(
                        gradient: Gradient(colors: [iconColor, iconColor.opacity(0.72)]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .frame(width: 34, height: 34)

                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                }

                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Spacer()
            }

            // Content
            VStack(spacing: 8) {
                content
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.systemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(iconColor.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: iconColor.opacity(0.07), radius: 10, x: 0, y: 3)
    }
}

struct MetricsSectionCard_Previews: PreviewProvider {
    static var previews: some View {
        MetricsSectionCard(
            title: "Foot Traffic & Demographics",
            icon: "person.3.fill",
            iconColor: .green
        ) {
            Text("Sample content for preview")
                .padding(.vertical, 4)
        }
        .padding()
        .background(Color(.systemGroupedBackground))
    }
}
