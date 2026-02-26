import SwiftUI

enum DesignTokens {
    
    struct ColorPalette {
        let backgroundPrimary: Color
        let backgroundSecondary: Color
        let borderSubtle: Color
        let textPrimary: Color
        let textSecondary: Color
        let accentPrimary: Color
        let statusError: Color
        let statusInfo: Color
        let statusSuccess: Color
        let badgeOffice: Color
        let badgeHospital: Color
        let badgeSchool: Color
        let badgeResidential: Color
        
        fileprivate init() {
            self.backgroundPrimary = Color(.systemBackground)
            self.backgroundSecondary = Color(.secondarySystemBackground)
            self.borderSubtle = Color.secondary.opacity(0.15)
            self.textPrimary = Color.primary
            self.textSecondary = Color.secondary
            self.accentPrimary = Color.accentColor
            self.statusError = Color.red
            self.statusInfo = Color.blue
            self.statusSuccess = Color.green
            self.badgeOffice = Color.blue
            self.badgeHospital = Color.red
            self.badgeSchool = Color.green
            self.badgeResidential = Color.purple
        }
    }
    
    struct Spacing {
        let xs: CGFloat
        let s: CGFloat
        let m: CGFloat
        let l: CGFloat
        let xl: CGFloat
        let xxl: CGFloat
        let xxxl: CGFloat
        
        fileprivate init() {
            self.xs = 4
            self.s = 8
            self.m = 12
            self.l = 16
            self.xl = 20
            self.xxl = 24
            self.xxxl = 32
        }
    }
    
    struct Radius {
        let small: CGFloat
        let medium: CGFloat
        let large: CGFloat
        
        fileprivate init() {
            self.small = 6
            self.medium = 8
            self.large = 12
        }
    }
    
    struct Typography {
        let caption2: Font
        let caption: Font
        let footnote: Font
        let body: Font
        let title2: Font
        let headline: Font
        
        fileprivate init() {
            self.caption2 = Font.caption2
            self.caption = Font.caption
            self.footnote = Font.footnote
            self.body = Font.body
            self.title2 = Font.title2
            self.headline = Font.headline
        }
    }
    
    static let colors = ColorPalette()
    static let spacing = Spacing()
    static let radius = Radius()
    static let typography = Typography()
}
