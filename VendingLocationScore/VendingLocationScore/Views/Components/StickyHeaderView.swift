import SwiftUI

struct StickyHeaderView<Content: View>: View {
    let title: String
    let icon: String?
    let iconColor: Color?
    let backgroundColor: Color
    let content: Content
    
    init(
        title: String,
        icon: String? = nil,
        iconColor: Color? = nil,
        backgroundColor: Color = Color(.systemBackground),
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.icon = icon
        self.iconColor = iconColor
        self.backgroundColor = backgroundColor
        self.content = content()
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Sticky Header
            HStack {
                if let icon = icon {
                    Image(systemName: icon)
                        .foregroundColor(iconColor ?? .primary)
                        .font(.title2)
                        .frame(width: 24)
                }
                
                Text(title)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(
                backgroundColor
                    .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
            )
            
            // Content
            content
        }
    }
}

#Preview {
    ScrollView {
        VStack(spacing: 0) {
            StickyHeaderView(
                title: "Financial Metrics",
                icon: "chart.line.uptrend.xyaxis",
                iconColor: .blue
            ) {
                VStack(spacing: 16) {
                    ForEach(1...10, id: \.self) { index in
                        HStack {
                            Text("Item \(index)")
                            Spacer()
                            Text("Value \(index)")
                        }
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
                .padding()
            }
        }
    }
}
