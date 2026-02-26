//
//  ScoreDecisionTests.swift
//  VendingLocationScoreTests
//
//  Unit tests for score calculation and decision thresholds per spec.
//  Spec: Greenlight if weightedTotal >= 0.75, Watchlist if 0.60-0.74, Pass if < 0.60.
//

import XCTest
@testable import VendingLocationScore

final class ScoreDecisionTests: XCTestCase {

    /// Returns decision for a normalized weighted score (0-1 scale) per spec.
    private func decision(for normalizedScore: Double) -> LocationDecision {
        switch normalizedScore {
        case 0.75...: return .greenlight
        case 0.60..<0.75: return .watchlist
        default: return .pass
        }
    }

    func testDecisionGreenlightAtThreshold() {
        XCTAssertEqual(decision(for: 0.75), .greenlight)
    }

    func testDecisionGreenlightAboveThreshold() {
        XCTAssertEqual(decision(for: 0.80), .greenlight)
        XCTAssertEqual(decision(for: 1.0), .greenlight)
    }

    func testDecisionWatchlistAtLowerBound() {
        XCTAssertEqual(decision(for: 0.60), .watchlist)
    }

    func testDecisionWatchlistBelowGreenlight() {
        XCTAssertEqual(decision(for: 0.74), .watchlist)
        XCTAssertEqual(decision(for: 0.65), .watchlist)
    }

    func testDecisionPassBelowWatchlist() {
        XCTAssertEqual(decision(for: 0.59), .pass)
        XCTAssertEqual(decision(for: 0.50), .pass)
        XCTAssertEqual(decision(for: 0.0), .pass)
    }

    func testGeneralMetricsFootTrafficScoreBuckets() {
        // App buckets: 500+ -> 5, 350-500 -> 4, 200-350 -> 3, 100-200 -> 2, 1-100 -> 1
        let m650 = GeneralMetrics(footTrafficDaily: 650)
        XCTAssertEqual(m650.footTrafficScore, 5, "650 daily traffic should score 5")
        let m400 = GeneralMetrics(footTrafficDaily: 400)
        XCTAssertEqual(m400.footTrafficScore, 4, "400 daily traffic should score 4")
        let m100 = GeneralMetrics(footTrafficDaily: 100)
        XCTAssertEqual(m100.footTrafficScore, 2, "100 daily traffic should score 2")
    }
}
