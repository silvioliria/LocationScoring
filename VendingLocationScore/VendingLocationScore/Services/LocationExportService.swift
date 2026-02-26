import Foundation
import SwiftData
import UIKit

/// Exports a location to CSV or PDF per spec. CSV uses prefixed column names; PDF is one page with Overview + key tables.
enum LocationExportService {

    // MARK: - CSV Export

    /// CSV header row matching README spec and CSVRoundTripTests contract.
    private static var csvHeader: String {
        [
            "location.id", "location.name", "location.address", "location.module", "location.createdAt", "location.updatedAt",
            "general.footTrafficDaily", "general.targetDemographicFit", "general.nearbyCompetition", "general.hostCommissionPct",
            "financials.avgTicket", "financials.daysOpenPerMonth", "financials.cogs", "financials.variableCosts",
            "financials.routeVisitCost", "financials.routeVisits", "financials.commissionPct",
            "financials.grossMonthly", "financials.netMonthly",
            "scorecard.overallScore", "decision"
        ].joined(separator: ",")
    }

    static func exportToCSV(_ location: Location) -> String {
        let net = location.financials?.netMonthly ?? 0
        let decision = decisionString(for: location)
        let overallScore = location.scorecard?.overallScore ?? 0

        let row: [String] = [
            location.id.uuidString,
            escapeCSV(location.name),
            escapeCSV(location.address),
            location.locationType.type.rawValue,
            iso8601(location.createdAt),
            iso8601(location.updatedAt),
            "\(location.generalMetrics?.footTrafficDaily ?? 0)",
            escapeCSV(location.generalMetrics?.targetDemographicFit ?? ""),
            escapeCSV(location.generalMetrics?.nearbyCompetition ?? ""),
            "\(location.generalMetrics?.hostCommissionPct ?? 0)",
            "\(location.financials?.avgTicket ?? 0)",
            "\(location.financials?.days ?? 0)",
            "\(location.financials?.cogs ?? 0)",
            "\(location.financials?.variableCosts ?? 0)",
            "\(location.financials?.routeVisitCost ?? 0)",
            "\(location.financials?.routeVisits ?? 0)",
            "\(location.financials?.commissionPct ?? 0)",
            "\(location.financials?.grossMonthly ?? 0)",
            "\(net)",
            "\(overallScore)",
            decision
        ]
        return csvHeader + "\n" + row.joined(separator: ",")
    }

    private static func escapeCSV(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") {
            return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return value
    }

    private static func iso8601(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }

    /// Parses a CSV string (our export format) and returns a new Location with prefilled data, or nil if parsing fails. Caller must insert and save.
    static func locationFromCSV(_ csv: String) -> Location? {
        let lines = csv.components(separatedBy: .newlines).filter { !$0.isEmpty }
        guard lines.count >= 2 else { return nil }
        let header = lines[0]
        let row = lines[1]
        let cols = parseCSVLine(row)
        let headers = header.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        guard let nameIdx = headers.firstIndex(of: "location.name"),
              let addrIdx = headers.firstIndex(of: "location.address"),
              let moduleIdx = headers.firstIndex(of: "location.module") else { return nil }
        let name = cols.count > nameIdx ? cols[nameIdx] : "Imported"
        let address = cols.count > addrIdx ? cols[addrIdx] : ""
        let moduleStr = cols.count > moduleIdx ? cols[moduleIdx] : "office"
        let type: LocationTypeEnum
        switch moduleStr.lowercased() {
        case "hospital": type = .hospital
        case "school": type = .school
        case "residential": type = .residential
        default: type = .office
        }
        let location = LocationManager.shared.createLocation(name: name, address: address, type: type, comment: "Imported from CSV")
        if let idx = headers.firstIndex(of: "general.footTrafficDaily"), cols.count > idx, let v = Int(cols[idx]) {
            location.generalMetrics?.footTrafficDaily = v
        }
        if let idx = headers.firstIndex(of: "general.targetDemographicFit"), cols.count > idx {
            location.generalMetrics?.targetDemographicFit = cols[idx]
        }
        if let idx = headers.firstIndex(of: "general.nearbyCompetition"), cols.count > idx {
            location.generalMetrics?.nearbyCompetition = cols[idx]
        }
        if let idx = headers.firstIndex(of: "general.hostCommissionPct"), cols.count > idx, let v = Double(cols[idx]) {
            location.generalMetrics?.hostCommissionPct = v
        }
        if let idx = headers.firstIndex(of: "financials.avgTicket"), cols.count > idx, let v = Double(cols[idx]) {
            location.financials?.avgTicket = v
        }
        if let idx = headers.firstIndex(of: "financials.daysOpenPerMonth"), cols.count > idx, let v = Int(cols[idx]) {
            location.financials?.days = v
        }
        if let idx = headers.firstIndex(of: "financials.cogs"), cols.count > idx, let v = Double(cols[idx]) {
            location.financials?.cogs = v
        }
        if let idx = headers.firstIndex(of: "financials.variableCosts"), cols.count > idx, let v = Double(cols[idx]) {
            location.financials?.variableCosts = v
        }
        if let idx = headers.firstIndex(of: "financials.routeVisitCost"), cols.count > idx, let v = Double(cols[idx]) {
            location.financials?.routeVisitCost = v
        }
        if let idx = headers.firstIndex(of: "financials.routeVisits"), cols.count > idx, let v = Int(cols[idx]) {
            location.financials?.routeVisits = v
        }
        if let idx = headers.firstIndex(of: "financials.commissionPct"), cols.count > idx, let v = Double(cols[idx]) {
            location.financials?.commissionPct = v
        }
        return location
    }

    private static func parseCSVLine(_ line: String) -> [String] {
        var result: [String] = []
        var current = ""
        var inQuotes = false
        for ch in line {
            if ch == "\"" {
                inQuotes.toggle()
            } else if (ch == "," && !inQuotes) {
                result.append(current.trimmingCharacters(in: .whitespaces))
                current = ""
            } else {
                current.append(ch)
            }
        }
        result.append(current.trimmingCharacters(in: .whitespaces))
        return result
    }

    private static func decisionString(for location: Location) -> String {
        guard let general = location.generalMetrics, let _ = location.scorecard else { return "pass" }
        let moduleScore: Double = {
            switch location.locationType.type {
            case .office: return location.officeMetrics?.calculateOverallScore() ?? 0
            case .hospital: return location.hospitalMetrics?.calculateOverallScore() ?? 0
            case .school: return location.schoolMetrics?.calculateOverallScore() ?? 0
            case .residential: return location.residentialMetrics?.calculateOverallScore() ?? 0
            case .industrial: return location.industrialMetrics?.calculateOverallScore() ?? 0
            }
        }()
        let footNorm = Double(general.footTrafficScore) / 5.0
        let weighted = (footNorm * 0.6) + (moduleScore * 0.4)
        switch weighted {
        case 0.75...1.0: return "greenlight"
        case 0.60..<0.75: return "watchlist"
        default: return "pass"
        }
    }

    // MARK: - PDF Export

    static func exportToPDF(_ location: Location) -> Data? {
        let pageWidth: CGFloat = 612
        let pageHeight: CGFloat = 792
        let margin: CGFloat = 36

        let format = UIGraphicsPDFRendererFormat()
        let bounds = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds, format: format)

        let data = renderer.pdfData { context in
            context.beginPage()
            var y = margin

            let titleAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 18),
                .foregroundColor: UIColor.black
            ]
            let headerAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 12),
                .foregroundColor: UIColor.darkGray
            ]
            let bodyAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11),
                .foregroundColor: UIColor.black
            ]

            "PerkPoint Location Evaluator".draw(at: CGPoint(x: margin, y: y), withAttributes: titleAttr)
            y += 24

            "Overview".draw(at: CGPoint(x: margin, y: y), withAttributes: headerAttr)
            y += 18

            "Site: \(location.name)".draw(at: CGPoint(x: margin, y: y), withAttributes: bodyAttr)
            y += 16
            "Address: \(location.address)".draw(at: CGPoint(x: margin, y: y), withAttributes: bodyAttr)
            y += 16
            "Module: \(location.locationType.displayName)".draw(at: CGPoint(x: margin, y: y), withAttributes: bodyAttr)
            y += 20

            "Foot Traffic (daily): \(location.generalMetrics?.footTrafficDaily ?? 0)".draw(at: CGPoint(x: margin, y: y), withAttributes: bodyAttr)
            y += 16
            let net = location.financials?.netMonthly ?? 0
            "Net Monthly: \(String(format: "$%.2f", net))".draw(at: CGPoint(x: margin, y: y), withAttributes: bodyAttr)
            y += 16
            let score = location.scorecard?.overallScore ?? 0
            "Weighted Score: \(String(format: "%.2f", score))".draw(at: CGPoint(x: margin, y: y), withAttributes: bodyAttr)
            y += 20

            "Decision: \(decisionString(for: location).capitalized)".draw(at: CGPoint(x: margin, y: y), withAttributes: headerAttr)
            y += 24

            if y < pageHeight - margin {
                let dateStr = ISO8601DateFormatter().string(from: Date())
            "Generated \(dateStr)".draw(at: CGPoint(x: margin, y: y), withAttributes: [.font: UIFont.systemFont(ofSize: 9), .foregroundColor: UIColor.gray])
            }
        }
        return data
    }
}
