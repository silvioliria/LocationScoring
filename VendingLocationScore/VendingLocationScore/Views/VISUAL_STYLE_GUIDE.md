# 🎨 Quick Visual Style Guide

## Typography Scale

```
.largeTitle     34pt  Bold      Screen Titles
.title          28pt  Bold      Major Headings  
.title2         22pt  Bold      Section Titles
.title3         20pt  Semibold  Subsection Titles
.headline       17pt  Semibold  List Headers
.body           17pt  Regular   Body Text
.callout        16pt  Regular   Emphasized Body
.subheadline    15pt  Regular   Secondary Text
.footnote       13pt  Regular   Fine Print
.caption        12pt  Regular   Captions
.caption2       11pt  Regular   Smallest Text
```

## Color Palette

### Text Colors
```
.primary         - Main text (adaptive)
.secondary       - Supporting text (60% opacity)
.tertiary        - Disabled text (40% opacity)
```

### Background Colors
```
.systemBackground                      - Level 1 (main)
.secondarySystemBackground             - Level 2 (cards)
.tertiarySystemBackground              - Level 3 (nested)
.systemGroupedBackground               - Grouped lists bg
.secondarySystemGroupedBackground      - Grouped list cells
```

### Semantic Colors
```
.blue      - Primary actions, links
.green     - Success, positive
.red       - Destructive, errors
.orange    - Warning, attention
.gray      - Neutral, disabled
```

## Spacing Scale

```
2pt   XXS   Extremely tight
4pt   XS    Very tight
8pt   SM    Default tight
12pt  MD    Default
16pt  LG    Sections
20pt  XL    Major sections
24pt  XXL   Screen sections
32pt  XXXL  Major breaks
```

## Component Sizing

### Buttons
```
Height:     44pt minimum (touch target)
Padding:    12pt vertical, 20pt horizontal
Corner:     10pt radius
Font:       Body Semibold
```

### Cards
```
Padding:    16pt all sides
Corner:     12pt radius
Shadow:     Subtle (2pt radius, 1pt offset)
Background: .secondarySystemGroupedBackground
```

### List Rows
```
Height:     44pt minimum
Padding:    8pt vertical, 16pt horizontal
Separator:  .5pt, system separator color
```

### Icons
```
Small:      16pt (inline with text)
Medium:     24pt (list items)
Large:      32pt (prominent features)
X-Large:    48pt+ (empty states, headers)
```

## Layout Patterns

### Screen Structure
```
NavigationStack
  └─ Content
      ├─ .navigationTitle("Title")
      ├─ .navigationBarTitleDisplayMode(.large)
      └─ .toolbar { }
```

### List Structure
```
List {
    ForEach(items) { item in
        NavigationLink {
            DetailView(item)
        } label: {
            RowView(item)
        }
        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
    }
}
.listStyle(.insetGrouped)
```

### Card Structure
```
StandardCard {
    VStack(alignment: .leading, spacing: 12) {
        SectionHeader("Title")
        
        VStack(spacing: 8) {
            InfoRow(label: "Field 1", value: "Value")
            InfoRow(label: "Field 2", value: "Value")
        }
    }
}
```

### Form Structure
```
ScrollView {
    VStack(spacing: 20) {
        // Section 1
        VStack(alignment: .leading, spacing: 12) {
            Text("Section Title")
                .font(.headline)
            
            TextField("Placeholder", text: $text)
                .textFieldStyle(.roundedBorder)
        }
        
        // Section 2
        VStack(alignment: .leading, spacing: 12) {
            Text("Section Title")
                .font(.headline)
            
            // Fields...
        }
        
        // Action
        PrimaryActionButton("Submit") {
            // action
        }
    }
    .padding(16)
}
```

## Component Quick Reference

### Buttons
```swift
// Primary action
PrimaryActionButton("Create", icon: "plus.circle") { }

// Secondary action
SecondaryActionButton("Cancel") { }

// Destructive action
Button("Delete", role: .destructive) { }
    .buttonStyle(StandardButtonStyle.Destructive())

// Toolbar button
ToolbarActionButton(icon: "gear", label: "Settings") { }
```

### Cards & Containers
```swift
// Standard card
StandardCard {
    // content
}

// Section with header
VStack(alignment: .leading, spacing: 16) {
    SectionHeader("Title", subtitle: "Subtitle", icon: "star")
    
    StandardCard {
        // content
    }
}
```

### Information Display
```swift
// Info row
InfoRow(label: "Name", value: "John Doe", icon: "person")

// Stat card
StatCard(
    title: "Total",
    value: "123",
    icon: "chart.bar",
    color: .blue
)

// Metric tile
MetricTile(
    title: "Revenue",
    value: "$1,234",
    icon: "dollarsign.circle",
    trend: .up("12%")
)
```

### Status & Feedback
```swift
// Badge
Badge("Active", icon: "checkmark", color: .green)

// Alert banner
AlertBanner(
    style: .warning,
    title: "Warning",
    message: "Action required"
)

// Loading
.loadingOverlay(isLoading, message: "Loading...")
```

### Empty States
```swift
ContentUnavailableView {
    Label("No Items", systemImage: "folder")
} description: {
    Text("Description here")
} actions: {
    PrimaryActionButton("Add Item") { }
}
```

## Animation Timing

```
Instant:   0ms     - No animation
Fast:      100ms   - Button press feedback
Quick:     200ms   - Quick transitions
Normal:    300ms   - Standard transitions
Slow:      500ms   - Deliberate changes
```

## Common Patterns

### Loading States
```swift
@State private var isLoading = false

var body: some View {
    content
        .loadingOverlay(isLoading, message: "Loading...")
}
```

### Error Handling
```swift
@State private var errorMessage: String?

var body: some View {
    content
        .alert("Error", isPresented: .constant(errorMessage != nil)) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
}
```

### Action Confirmation
```swift
@State private var showingDeleteAlert = false
@State private var itemToDelete: Item?

// Trigger
Button("Delete", role: .destructive) {
    itemToDelete = item
    showingDeleteAlert = true
}

// Alert
.alert("Confirm Delete", isPresented: $showingDeleteAlert) {
    Button("Delete", role: .destructive) {
        // delete itemToDelete
    }
    Button("Cancel", role: .cancel) { }
} message: {
    Text("This action cannot be undone.")
}
```

### Form Validation
```swift
@State private var nameError: String?

TextField("Name", text: $name)
    .textFieldStyle(.roundedBorder)
    .onChange(of: name) { validateName() }

if let error = nameError {
    Text(error)
        .font(.caption)
        .foregroundStyle(.red)
}

func validateName() {
    if name.isEmpty {
        nameError = "Name is required"
    } else {
        nameError = nil
    }
}
```

## Accessibility Essentials

```swift
// Labels
.accessibilityLabel("Descriptive label")
.accessibilityHint("What happens when activated")

// Touch targets
.frame(minWidth: 44, minHeight: 44)

// Dynamic Type
.font(.body) // Automatically scales

// VoiceOver grouping
.accessibilityElement(children: .combine)

// Custom actions
.accessibilityAction(named: "Delete") { }
```

## Dark Mode Support

```swift
// Always use semantic colors
.foregroundStyle(.primary)           // Not .black
.background(Color(.systemBackground)) // Not .white

// Test both modes
#Preview("Light") {
    ContentView()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ContentView()
        .preferredColorScheme(.dark)
}
```

## Common Mistakes to Avoid

### ❌ Don't Do This
```swift
// Hardcoded colors
.foregroundColor(.black)
.background(.white)

// Hardcoded sizes
.padding(17)
.font(.system(size: 19))

// Custom button styling
Button("Action") { }
    .padding()
    .background(Color.blue)
    .cornerRadius(8)

// Mixed navigation
NavigationView {
    TabView {
        NavigationLink { }
    }
}
```

### ✅ Do This Instead
```swift
// Semantic colors
.foregroundStyle(.primary)
.background(Color(.systemBackground))

// Standard spacing
.padding(16)
.font(.body)

// Standard button
PrimaryActionButton("Action") { }

// Clean navigation
NavigationStack {
    List {
        NavigationLink { }
    }
}
```

---

## Quick Setup Checklist

When creating a new view:

1. [ ] Use `NavigationStack` (not NavigationView)
2. [ ] Use semantic colors (not hardcoded)
3. [ ] Use standard spacing (4, 8, 12, 16, 20, 24)
4. [ ] Use standard typography (.headline, .body, etc.)
5. [ ] Use standard buttons (PrimaryActionButton, etc.)
6. [ ] Use StandardCard for containers
7. [ ] Add haptic feedback to actions
8. [ ] Add accessibility labels
9. [ ] Test in dark mode
10. [ ] Test with Dynamic Type

---

*Keep this guide handy while coding!*
*When in doubt, look at Settings.app or other system apps for inspiration.*
