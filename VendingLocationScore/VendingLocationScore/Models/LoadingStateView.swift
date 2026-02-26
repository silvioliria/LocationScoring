import SwiftUI

// MARK: - Standardized Loading States

/// Professional loading state components following iOS design guidelines
struct LoadingStateView: View {
    enum Style {
        case fullScreen
        case inline
        case overlay
    }
    
    let message: String?
    let style: Style
    
    init(message: String? = nil, style: Style = .fullScreen) {
        self.message = message
        self.style = style
    }
    
    var body: some View {
        Group {
            switch style {
            case .fullScreen:
                fullScreenLoading
            case .inline:
                inlineLoading
            case .overlay:
                overlayLoading
            }
        }
    }
    
    // MARK: - Full Screen Loading
    
    private var fullScreenLoading: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.2)
                .tint(.accentColor)
            
            if let message = message {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
    
    // MARK: - Inline Loading
    
    private var inlineLoading: some View {
        HStack(spacing: 12) {
            ProgressView()
                .tint(.accentColor)
            
            if let message = message {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
    }
    
    // MARK: - Overlay Loading
    
    private var overlayLoading: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.3)
                    .tint(.white)
                
                if let message = message {
                    Text(message)
                        .font(.headline)
                        .foregroundStyle(.white)
                }
            }
            .padding(32)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
        }
    }
}

// MARK: - Skeleton Loading Views

/// Skeleton placeholder for list items
struct SkeletonListRow: View {
    @State private var isAnimating = false
    
    var body: some View {
        HStack(spacing: 16) {
            // Left side placeholder
            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.secondary.opacity(0.2))
                    .frame(width: 150, height: 16)
                
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.secondary.opacity(0.2))
                    .frame(width: 200, height: 14)
                
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.secondary.opacity(0.2))
                    .frame(width: 100, height: 12)
            }
            
            Spacer()
            
            // Right side placeholder
            Circle()
                .fill(Color.secondary.opacity(0.2))
                .frame(width: 42, height: 42)
        }
        .padding(.vertical, 12)
        .opacity(isAnimating ? 0.5 : 1.0)
        .animation(
            .easeInOut(duration: 0.8)
                .repeatForever(autoreverses: true),
            value: isAnimating
        )
        .onAppear {
            isAnimating = true
        }
    }
}

// MARK: - View Extensions

extension View {
    /// Adds a full-screen loading overlay
    func loadingOverlay(_ isLoading: Bool, message: String? = nil) -> some View {
        overlay {
            if isLoading {
                LoadingStateView(message: message, style: .overlay)
            }
        }
    }
}

#Preview {
    VStack(spacing: 40) {
        LoadingStateView(message: "Loading locations...", style: .inline)
        
        SkeletonListRow()
        
        LoadingStateView(message: "Processing...", style: .overlay)
    }
    .padding()
}
