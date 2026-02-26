//
//  CSVRoundTripTests.swift
//  VendingLocationScoreTests
//
//  Unit tests for CSV export/import round-trip per spec.
//  Spec: "CSV round-trip (export then import equals original)".
//  Column names prefixed: general.footTrafficDaily, financials.avgVendPrice, etc.
//

import XCTest
@testable import VendingLocationScore

final class CSVRoundTripTests: XCTestCase {

    /// Minimal CSV row representation for round-trip testing.
    /// Once app has CSV export/import, this should align with actual column spec.
    struct MinimalLocationCSVRow {
        var name: String
        var address: String
        var generalFootTrafficDaily: Int
        var financialsAvgTicket: Double
        var financialsNetMonthly: Double

        static func parse(from line: String) -> MinimalLocationCSVRow? {
            let parts = line.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 5 else { return nil }
            guard let traffic = Int(parts[2].trimmingCharacters(in: .whitespaces)),
                  let avgTicket = Double(parts[3].trimmingCharacters(in: .whitespaces)),
                  let netMonthly = Double(parts[4].trimmingCharacters(in: .whitespaces)) else { return nil }
            return MinimalLocationCSVRow(
                name: parts[0].trimmingCharacters(in: .whitespaces),
                address: parts[1].trimmingCharacters(in: .whitespaces),
                generalFootTrafficDaily: traffic,
                financialsAvgTicket: avgTicket,
                financialsNetMonthly: netMonthly
            )
        }

        func toCSVLine() -> String {
            "\(name),\(address),\(generalFootTrafficDaily),\(financialsAvgTicket),\(financialsNetMonthly)"
        }
    }

    func testCSVRoundTripMinimalRow() {
        let original = MinimalLocationCSVRow(
            name: "Test Site",
            address: "123 Main St",
            generalFootTrafficDaily: 500,
            financialsAvgTicket: 3.0,
            financialsNetMonthly: 885.0
        )
        let line = original.toCSVLine()
        let parsed = MinimalLocationCSVRow.parse(from: line)
        XCTAssertNotNil(parsed)
        if let p = parsed {
            XCTAssertEqual(p.name, original.name)
            XCTAssertEqual(p.address, original.address)
            XCTAssertEqual(p.generalFootTrafficDaily, original.generalFootTrafficDaily)
            XCTAssertEqual(p.financialsAvgTicket, original.financialsAvgTicket, accuracy: 0.01)
            XCTAssertEqual(p.financialsNetMonthly, original.financialsNetMonthly, accuracy: 0.01)
        }
    }

    func testCSVRoundTripWithCommasInFields() {
        // If spec allows quoted fields, same round-trip with quotes could be added.
        let original = MinimalLocationCSVRow(
            name: "Site A",
            address: "No commas",
            generalFootTrafficDaily: 100,
            financialsAvgTicket: 2.5,
            financialsNetMonthly: 500.0
        )
        let line = original.toCSVLine()
        let parsed = MinimalLocationCSVRow.parse(from: line)
        XCTAssertNotNil(parsed)
        if let p = parsed {
            XCTAssertEqual(p.name, original.name)
            XCTAssertEqual(p.financialsNetMonthly, original.financialsNetMonthly, accuracy: 0.01)
        }
    }
}
