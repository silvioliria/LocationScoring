import UIKit

/// Centralized haptic feedback for save and export actions (spec: haptics on save/export).
enum HapticHelper {
    /// Call on successful save (e.g. Save All, Edit Save, Create Location).
    static func saveSuccess() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }

    /// Call when PDF or CSV export has completed and is about to be shared.
    static func exportSuccess() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
    
    /// Call for warning or destructive actions (e.g. delete confirmation).
    static func warning() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
    }
    
    /// Call for selection changes (e.g. button taps, picker selections).
    static func selectionChanged() {
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }
}
