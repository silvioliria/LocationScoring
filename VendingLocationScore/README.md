# VendingLocationScore (PerkPoint Location Evaluator)

Offline-first iOS app for **PerkPoint: Amenity Machines** to evaluate potential locations for amenity/vending machines. Replaces a spreadsheet-based workflow with the same metrics, scores, and go/no-go decisions.

## Overview

- **Create and manage Locations** — one record per site (apartment tower, office, hospital, school, townhomes).
- **Structured inputs** — General, Module-specific, Financials, and Scorecard sections with auto-calculated profitability and weighted score.
- **One-page Overview** — traffic-light **Decision**: Greenlight (≥0.75), Watchlist (0.60–0.74), Pass (&lt;0.60).
- **Offline-first** — local persistence with SwiftData; optional auth and user profile; CSV/PDF export per spec.

## Tech Stack

- **Platform:** iOS 16+, SwiftUI
- **Persistence:** SwiftData
- **Architecture:** MVVM-style with service layer (`DataManagementService`) and repository pattern (`RepositoryProtocol`, `LocationRepository`, `MetricsRepository`)

## Data Model (high level)

| Entity | Role |
|--------|------|
| **Location** | Central record: id, name, address, type (office / hospital / school / residential). Relations: GeneralMetrics, Financials, Scorecard, and one of OfficeMetrics, HospitalMetrics, SchoolMetrics, ResidentialMetrics. |
| **GeneralMetrics** | footTrafficDaily, ratings (1–5), notes. Drives foot-traffic score and part of weighted score. |
| **Financials** | Inputs: avgTicket, capturePct, days, cogs, variableCosts, routeVisitCost, routeVisits, commissionPct. Derived: grossMonthly, productCostsMonthly, routeCostsMonthly, commissionMonthly, netMonthly. |
| **Scorecard** | Overall and dimension scores; used with GeneralMetrics for weighted total and decision. |
| **Module metrics** | OfficeMetrics, HospitalMetrics, SchoolMetrics, ResidentialMetrics — type-specific fields and ratings. |

A more detailed spec is in [VendingLocationScore/Documentation/ProjectDescription.md](VendingLocationScore/Documentation/ProjectDescription.md).

## How to Run, Build, and Test

1. **Open the project**  
   Open `VendingLocationScore.xcodeproj` in Xcode.

2. **Run the app**  
   Select the **VendingLocationScore** scheme and a simulator or device, then Run (⌘R).

3. **Build**  
   Product → Build (⌘B).

4. **Run unit tests**  
   Product → Test (⌘U), or run the **VendingLocationScoreTests** target.  
   Tests include:
   - **FinancialCalculationsTests** — spec acceptance formula (e.g. net monthly = 885 for the given inputs).
   - **ScoreDecisionTests** — decision thresholds (Greenlight / Watchlist / Pass) and foot-traffic score buckets.
   - **CSVRoundTripTests** — minimal CSV encode/decode round-trip (full app CSV export/import to be aligned with this).
   - **LazyLoadingServiceTests** — pagination and memory behavior.

## CSV Column Spec (target)

Per product spec, CSV export should flatten one location per file with prefixed column names, for example:

- **General:** `general.footTrafficDaily`, `general.targetDemographicFit`, `general.nearbyCompetition`, `general.hostCommissionPct`, plus notes and ratings as defined.
- **Financials:** `financials.avgVendPrice` (or `financials.avgTicket`), `financials.expectedTxPerDay`, `financials.daysOpenPerMonth`, `financials.cogsPerVend`, `financials.varOpPerVend`, `financials.routeCostPerVisit`, `financials.routeVisitsPerMonth`, `financials.hostCommissionPct`, and derived fields if exported.
- **Scorecard:** overall and dimension scores, decision.
- **Location:** `location.id`, `location.name`, `location.address`, `location.module`, `location.createdAt`, `location.updatedAt`.

Import should accept a CSV that follows this spec to prefill a new Location. Unit test `CSVRoundTripTests` defines a minimal round-trip contract; app export/import should match or extend it.

## Mapping from spreadsheet to app sections

| Spreadsheet / concept | App section / model |
|------------------------|----------------------|
| Site info, name, address, type | **Location** (Create Location / Overview); **LocationType** |
| Foot traffic, demographics, competition, visibility, security, parking, amenities, commission | **General** → **GeneralMetrics** |
| Office / Hospital / School / Residential specific fields | **Module** → **OfficeMetrics**, **HospitalMetrics**, **SchoolMetrics**, **ResidentialMetrics** |
| Revenue, costs, route, commission, net | **Financials** → **Financials** (inputs + derived) |
| Weighted dimensions, foot traffic score, decision | **Scorecard** + **GeneralMetrics** (weighted score, Greenlight / Watchlist / Pass) |

## Documentation

- **Design and architecture:** `VendingLocationScore/Documentation/DESIGN_PATTERNS_AND_ARCHITECTURE_RULES.md`
- **Design system:** `VendingLocationScore/Documentation/DESIGN_SYSTEM_SUMMARY.md`
- **Refactoring and weight system:** `REFACTORING_IMPROVEMENTS_SUMMARY.md`, `IMPLEMENTED_WEIGHT_SYSTEM.md` in the same Documentation folder.

## Localization

The app is **English-only** for the current release. User-facing strings are gradually moved to `VendingLocationScore/en.lproj/Localizable.strings`; use `String(localized:)` for new copy to keep the codebase ready for future localization.

## License and attribution

PerkPoint: Amenity Machines — internal use as specified by the project.
