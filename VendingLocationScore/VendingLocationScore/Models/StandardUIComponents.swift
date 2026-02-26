import SwiftUI

// MARK: - Professional UI Component Library

/// This file contains all standardized, HIG-compliant UI components
/// for consistent use throughout the application

// MARK: - Standard Card

/// Professional card component following iOS design guidelines
struct StandardCard<Content: View>: View {
    let content: Content
    let padding: CGFloat
    let cornerRadius: CGFloat
    
    init(
        padding: CGFloat = 16,
        cornerRadius: CGFloat = 12,
        @ViewBuilder content: () -> Content
    ) {
        self.content = content()
        self.padding = padding
        self.cornerRadius = cornerRadius
    }
    
    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
            )
    }
}

// MARK: - Section Header

/// Standard section header with optional action button
struct SectionHeader: View {
    let title: String
    let subtitle: String?
    let icon: String?
    let action: (() -> Void)?
    let actionLabel: String?
    
    init(
        _ title: String,
        subtitle: String? = nil,
        icon: String? = nil,
        actionLabel: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.actionLabel = actionLabel
        self.action = action
    }
    
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
            
            if let actionLabel = actionLabel, let action = action {
                Button(action: action) {
                    Text(actionLabel)
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

// MARK: - Info Row

/// Standard information row for displaying label-value pairs
struct InfoRow: View {
    let label: String
    let value: String
    let icon: String?
    let valueColor: Color
    
    init(
        label: String,
        value: String,
        icon: String? = nil,
        valueColor: Color = .primary
    ) {
        self.label = label
        self.value = value
        self.icon = icon
        self.valueColor = valueColor
    }
    
    var body: some View {
        HStack(spacing: 12) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .frame(width: 24)
            }
            
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Spacer()
            
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(valueColor)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

// MARK: - Stat Card

/// Compact statistic display card
struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    let subtitle: String?
    
    init(
        title: String,
        value: String,
        icon: String,
        color: Color = .accentColor,
        subtitle: String? = nil
    ) {
        self.title = title
        self.value = value
        self.icon = icon
        self.color = color
        self.subtitle = subtitle
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(color)
                
                Spacer()
            }
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(.primary)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

// MARK: - Badge

/// Professional badge component for status indicators
struct Badge: View {
    enum Style {
        case filled
        case outlined
        case subtle
    }
    
    let text: String
    let icon: String?
    let color: Color
    let style: Style
    
    init(
        _ text: String,
        icon: String? = nil,
        color: Color = .accentColor,
        style: Style = .filled
    ) {
        self.text = text
        self.icon = icon
        self.color = color
        self.style = style
    }
    
    var body: some View {
        HStack(spacing: 4) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.caption2)
            }
            
            Text(text)
                .font(.caption)
                .fontWeight(.semibold)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(badgeBackground)
        .foregroundStyle(badgeForeground)
    }
    
    @ViewBuilder
    private var badgeBackground: some View {
        switch style {
        case .filled:
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(color)
        case .outlined:
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(color, lineWidth: 1.5)
        case .subtle:
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(color.opacity(0.15))
        }
    }
    
    private var badgeForeground: Color {
        switch style {
        case .filled:
            return .white
        case .outlined, .subtle:
            return color
        }
    }
}

// MARK: - Divider with Label

/// Section divider with optional label
struct LabeledDivider: View {
    let label: String?
    
    init(_ label: String? = nil) {
        self.label = label
    }
    
    var body: some View {
        HStack(spacing: 12) {
            if let label = label {
                Text(label)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
            }
            
            Rectangle()
                .fill(Color(.separator))
                .frame(height: 0.5)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

// MARK: - Metric Tile

/// Standard metric display tile
struct MetricTile: View {
    let title: String
    let value: String
    let icon: String
    let trend: Trend?
    
    enum Trend {
        case up(String)
        case down(String)
        case neutral(String)
        
        var icon: String {
            switch self {
            case .up: return "arrow.up.right"
            case .down: return "arrow.down.right"
            case .neutral: return "arrow.right"
            }
        }
        
        var color: Color {
            switch self {
            case .up: return .green
            case .down: return .red
            case .neutral: return .secondary
            }
        }
        
        var label: String {
            switch self {
            case .up(let text), .down(let text), .neutral(let text):
                return text
            }
        }
    }
    
    init(
        title: String,
        value: String,
        icon: String,
        trend: Trend? = nil
    ) {
        self.title = title
        self.value = value
        self.icon = icon
        self.trend = trend
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                if let trend = trend {
                    HStack(spacing: 4) {
                        Image(systemName: trend.icon)
                            .font(.caption2)
                        Text(trend.label)
                            .font(.caption2)
                            .fontWeight(.medium)
                    }
                    .foregroundStyle(trend.color)
                }
            }
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundStyle(.primary)
            
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

// MARK: - Alert Banner

/// In-app alert banner for notifications and status messages
struct AlertBanner: View {
    enum Style {
        case info
        case success
        case warning
        case error
        
        var icon: String {
            switch self {
            case .info: return "info.circle.fill"
            case .success: return "checkmark.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            case .error: return "xmark.circle.fill"
            }
        }
        
        var color: Color {
            switch self {
            case .info: return .blue
            case .success: return .green
            case .warning: return .orange
            case .error: return .red
            }
        }
    }
    
    let style: Style
    let title: String
    let message: String?
    let action: (() -> Void)?
    let actionLabel: String?
    
    init(
        style: Style,
        title: String,
        message: String? = nil,
        actionLabel: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.style = style
        self.title = title
        self.message = message
        self.actionLabel = actionLabel
        self.action = action
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: style.icon)
                .font(.title3)
                .foregroundStyle(style.color)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                
                if let message = message {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
            
            if let actionLabel = actionLabel, let action = action {
                Button(action: action) {
                    Text(actionLabel)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(style.color)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(style.color.opacity(0.1))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(style.color.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Preview

#Preview {
    ScrollView {
        VStack(spacing: 24) {
            SectionHeader("Components", subtitle: "UI Library")
            
            StandardCard {
                VStack(spacing: 16) {
                    InfoRow(label: "Location", value: "123 Main St", icon: "mappin")
                    InfoRow(label: "Score", value: "4.5", icon: "star.fill", valueColor: .orange)
                }
            }
            
            HStack(spacing: 12) {
                StatCard(
                    title: "Total",
                    value: "12",
                    icon: "chart.bar.fill",
                    color: .blue
                )
                
                StatCard(
                    title: "Active",
                    value: "8",
                    icon: "checkmark.circle.fill",
                    color: .green,
                    subtitle: "+2 this week"
                )
            }
            
            HStack(spacing: 8) {
                Badge("Active", icon: "checkmark", color: .green)
                Badge("Pending", icon: "clock", color: .orange, style: .outlined)
                Badge("Draft", color: .gray, style: .subtle)
            }
            
            MetricTile(
                title: "Revenue",
                value: "$12,450",
                icon: "dollarsign.circle.fill",
                trend: .up("12%")
            )
            
            AlertBanner(
                style: .warning,
                title: "Incomplete Data",
                message: "Some metrics are missing. Complete the form to see full analysis.",
                actionLabel: "Review",
                action: {}
            )
        }
        .padding()
    }
    .background(Color(.systemGroupedBackground))
}
