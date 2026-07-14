# PerkPoint Location Evaluator

iOS app (Swift/SwiftUI + SwiftData, iOS 17+, Xcode 15+) that helps vending/amenity machine operators score and rank candidate locations.

## Project layout

```
VendingLocationScore/
  VendingLocationScore/          # main target
    Config/                      # AppConfig (feature flags), LazyLoadingConfig
    Models/                      # SwiftData @Model types
    Services/                    # Business logic, repositories, data service
      Repositories/              # BaseRepository, LocationRepository, MetricsRepository
      Migration/                 # DataMigrationService
    Views/                       # SwiftUI views
      Shared/                    # Theme, reusable components
  VendingLocationScoreTests/     # Unit tests
  VendingLocationScoreUITests/   # UI tests
```

## Build & run

Open `VendingLocationScore/VendingLocationScore.xcodeproj` in Xcode, select a simulator, and press Run. There is no command-line build script.

## Key architectural decisions

- **SwiftData** for persistence (not CoreData). All `@Model` types live in `Models/`.
- **MVVM + repository pattern**: views talk to `ObservableObject` view-models; data access goes through repository protocols in `Services/Repositories/`.
- **LocalDataService** is the only active data service; CloudKit support is commented out pending an Apple Developer Team upgrade.
- **Authentication**: Google Sign-In is disabled (`AppConfig.enableGoogleSignIn = false`). Debug login is available only in `#if DEBUG` builds (`AppConfig.isDebugMode`).

## Schema migration

If a SwiftData schema change causes `ModelContainer` creation to fail, **do not wipe the store**. Implement a `VersionedSchema` + `SchemaMigrationPlan` following Apple's migration guide. The app will `fatalError` on migration failure so the problem is visible during development.

## Debug notes

- `AppConfig.isDebugMode` is `true` only in `#if DEBUG` builds — this gates the debug bypass login.
- Preview containers use `ModelConfiguration(isStoredInMemoryOnly: true)` to avoid disk I/O and migration failures.
- `print()` logging in services is wrapped in `#if DEBUG`.
