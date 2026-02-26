import SwiftUI

// MARK: - iOS-Compliant Button Styles

/// Professional button system following iOS design guidelines
/// Replaces inconsistent custom button styles with HIG-compliant versions

// MARK: - Standard Button Styles

struct StandardButtonStyle {
    /// Primary action button - prominent, blue, for main actions
    struct Primary: ButtonStyle {
        let isLoading: Bool
        
        init(isLoading: Bool = false) {
            self.isLoading = isLoading
        }
        
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(minHeight: 44)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.accentColor)
                )
                .opacity(configuration.isPressed ? 0.7 : 1.0)
                .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
                .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
                .overlay {
                    if isLoading {
                        ProgressView()
                            .tint(.white)
                    }
                }
        }
    }
    
    /// Secondary action button - outlined, for alternative actions
    struct Secondary: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .font(.body.weight(.medium))
                .foregroundStyle(Color.accentColor)
                .frame(minHeight: 44)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.accentColor, lineWidth: 1.5)
                )
                .opacity(configuration.isPressed ? 0.7 : 1.0)
                .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
                .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
        }
    }
    
    /// Destructive action button - red, for delete/remove actions
    struct Destructive: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(minHeight: 44)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.red)
                )
                .opacity(configuration.isPressed ? 0.7 : 1.0)
                .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
                .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
        }
    }
    
    /// Tertiary button - plain text, for minor actions
    struct Tertiary: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .font(.body.weight(.medium))
                .foregroundStyle(Color.accentColor)
                .frame(minHeight: 44)
                .opacity(configuration.isPressed ? 0.5 : 1.0)
                .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
        }
    }
}

// MARK: - Convenience Button Components

/// Primary action button with built-in loading state
struct PrimaryActionButton: View {
    let title: String
    let icon: String?
    let isLoading: Bool
    let action: () -> Void
    
    init(
        _ title: String,
        icon: String? = nil,
        isLoading: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.isLoading = isLoading
        self.action = action
    }
    
    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            HStack(spacing: 8) {
                if let icon = icon, !isLoading {
                    Image(systemName: icon)
                }
                Text(title)
            }
        }
        .buttonStyle(StandardButtonStyle.Primary(isLoading: isLoading))
        .disabled(isLoading)
    }
}

/// Secondary action button
struct SecondaryActionButton: View {
    let title: String
    let icon: String?
    let action: () -> Void
    
    init(
        _ title: String,
        icon: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.action = action
    }
    
    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            HStack(spacing: 8) {
                if let icon = icon {
                    Image(systemName: icon)
                }
                Text(title)
            }
        }
        .buttonStyle(StandardButtonStyle.Secondary())
    }
}

/// Toolbar button with proper sizing and feedback
struct ToolbarActionButton: View {
    let icon: String
    let label: String?
    let action: () -> Void
    
    init(
        icon: String,
        label: String? = nil,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.label = label
        self.action = action
    }
    
    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            if let label = label {
                Label(label, systemImage: icon)
            } else {
                Image(systemName: icon)
                    .imageScale(.large)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
        }
    }
}

// MARK: - Floating Action Button (FAB)

/// Floating action button for primary screen actions
struct FloatingActionButton: View {
    let icon: String
    let label: String?
    let action: () -> Void
    
    init(
        icon: String,
        label: String? = nil,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.label = label
        self.action = action
    }
    
    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            if let label = label {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                    Text(label)
                        .font(.body.weight(.semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            } else {
                Image(systemName: icon)
                    .imageScale(.large)
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
            }
        }
        .background(
            RoundedRectangle(
                cornerRadius: label == nil ? 28 : 28,
                style: .continuous
            )
            .fill(Color.accentColor)
            .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
        )
    }
}

// MARK: - Button Group

/// Standard button group for action sheets and forms
struct ButtonGroup: View {
    let primaryTitle: String
    let primaryAction: () -> Void
    let secondaryTitle: String?
    let secondaryAction: (() -> Void)?
    let isLoading: Bool
    
    init(
        primaryTitle: String,
        primaryAction: @escaping () -> Void,
        secondaryTitle: String? = nil,
        secondaryAction: (() -> Void)? = nil,
        isLoading: Bool = false
    ) {
        self.primaryTitle = primaryTitle
        self.primaryAction = primaryAction
        self.secondaryTitle = secondaryTitle
        self.secondaryAction = secondaryAction
        self.isLoading = isLoading
    }
    
    var body: some View {
        VStack(spacing: 12) {
            PrimaryActionButton(
                primaryTitle,
                isLoading: isLoading,
                action: primaryAction
            )
            
            if let secondaryTitle = secondaryTitle,
               let secondaryAction = secondaryAction {
                SecondaryActionButton(
                    secondaryTitle,
                    action: secondaryAction
                )
            }
        }
    }
}

// MARK: - Extensions

extension View {
    /// Adds standard button press animation
    func buttonPressAnimation() -> some View {
        self
            .contentShape(Rectangle())
            .hoverEffect()
    }
}

// MARK: - Preview

#Preview {
    ScrollView {
        VStack(spacing: 24) {
            Group {
                Text("Primary Actions")
                    .font(.headline)
                
                PrimaryActionButton("Create Location", icon: "plus.circle.fill") {
                    print("Primary action")
                }
                
                PrimaryActionButton("Loading...", isLoading: true) {
                    print("Loading action")
                }
            }
            
            Group {
                Text("Secondary Actions")
                    .font(.headline)
                
                SecondaryActionButton("Cancel", icon: "xmark") {
                    print("Secondary action")
                }
            }
            
            Group {
                Text("Button Groups")
                    .font(.headline)
                
                ButtonGroup(
                    primaryTitle: "Save Changes",
                    primaryAction: { print("Save") },
                    secondaryTitle: "Cancel",
                    secondaryAction: { print("Cancel") }
                )
            }
            
            Group {
                Text("Floating Action Button")
                    .font(.headline)
                
                FloatingActionButton(icon: "plus") {
                    print("FAB tapped")
                }
                
                FloatingActionButton(icon: "plus", label: "Add") {
                    print("FAB with label tapped")
                }
            }
        }
        .padding()
    }
}
