import SwiftUI
import SwiftData

struct FinancialsView: View {
    let location: Location
    let onDataChanged: () -> Void

    @State private var localFinancials: Financials?
    @State private var showingAlert = false
    @State private var alertMessage = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                // Traffic & Conversion
                FinancialSectionCard(
                    title: "Traffic & Conversion",
                    icon: "person.3.fill",
                    accentColor: .blue
                ) {
                    HStack(alignment: .top, spacing: 12) {
                        FinancialIntegerInputField(
                            title: "Daily Foot Traffic",
                            placeholder: "100",
                            value: footTrafficBinding,
                            notes: localFinancials?.footTrafficDailyNotes
                        )
                        FinancialInputField(
                            title: "Capture Rate",
                            placeholder: "5.00",
                            value: capturePctBinding,
                            format: .percentage,
                            notes: localFinancials?.capturePctNotes
                        )
                    }
                }

                // Transaction Metrics
                FinancialSectionCard(
                    title: "Transaction Metrics",
                    icon: "creditcard.fill",
                    accentColor: .green
                ) {
                    HStack(alignment: .top, spacing: 12) {
                        FinancialIntegerInputField(
                            title: "Days per Month",
                            placeholder: "30",
                            value: daysBinding,
                            notes: localFinancials?.daysNotes
                        )
                        FinancialInputField(
                            title: "Average Ticket",
                            placeholder: "2.50",
                            value: avgTicketBinding,
                            format: .currency,
                            notes: localFinancials?.avgTicketNotes
                        )
                    }
                }

                // Cost Metrics
                FinancialSectionCard(
                    title: "Cost Metrics",
                    icon: "dollarsign.circle.fill",
                    accentColor: .red
                ) {
                    HStack(alignment: .top, spacing: 12) {
                        FinancialInputField(
                            title: "COGS per Vend",
                            placeholder: "0.75",
                            value: cogsBinding,
                            format: .currency,
                            notes: localFinancials?.cogsNotes
                        )
                        FinancialInputField(
                            title: "Variable Costs",
                            placeholder: "0.25",
                            value: variableCostsBinding,
                            format: .currency,
                            notes: localFinancials?.variableCostsNotes
                        )
                    }
                }

                // Route Metrics
                FinancialSectionCard(
                    title: "Route Metrics",
                    icon: "car.fill",
                    accentColor: .orange
                ) {
                    HStack(alignment: .top, spacing: 12) {
                        FinancialInputField(
                            title: "Visit Cost",
                            placeholder: "50.00",
                            value: routeVisitCostBinding,
                            format: .currency,
                            notes: localFinancials?.routeVisitCostNotes
                        )
                        FinancialIntegerInputField(
                            title: "Visits / Month",
                            placeholder: "4",
                            value: routeVisitsBinding,
                            notes: localFinancials?.routeVisitsNotes
                        )
                    }
                }

                // Financial Terms
                FinancialSectionCard(
                    title: "Financial Terms",
                    icon: "handshake.fill",
                    accentColor: .purple
                ) {
                    VStack(spacing: 12) {
                        HStack(alignment: .top, spacing: 12) {
                            FinancialInputField(
                                title: "Host Commission",
                                placeholder: "15.00",
                                value: commissionPctBinding,
                                format: .percentage,
                                notes: localFinancials?.commissionPctNotes
                            )
                            FinancialInputField(
                                title: "CAPEX",
                                placeholder: "0.00",
                                value: capexBinding,
                                format: .currency,
                                notes: localFinancials?.capexNotes
                            )
                        }
                        HStack(alignment: .top, spacing: 12) {
                            FinancialInputField(
                                title: "Machine Leasing",
                                placeholder: "0.00",
                                value: machineLeasingBinding,
                                format: .currency,
                                notes: localFinancials?.machineLeasingMonthlyNotes
                            )
                            FinancialInputField(
                                title: "Other Monthly Costs",
                                placeholder: "0.00",
                                value: otherMonthlyCostsBinding,
                                format: .currency,
                                notes: localFinancials?.otherMonthlyCostsNotes
                            )
                        }
                    }
                }

                // Calculated Results
                FinancialResultsCard(
                    results: FinancialResultsCard.FinancialResults(
                        expectedTransactionsPerDay: calculatedTxDay,
                        grossRevenueMonthly: calculatedGrossMonthly,
                        productCostsMonthly: calculatedProductCostsMonthly,
                        routeCostsMonthly: calculatedRouteCostsMonthly,
                        commissionMonthly: calculatedCommissionMonthly,
                        netProfitMonthly: calculatedNetMonthly,
                        perVendMarginPct: calculatedPerVendMarginPct,
                        breakevenTxDay: calculatedBreakevenTxDay,
                        paybackMonths: calculatedCapex > 0 ? calculatedPaybackMonths : nil
                    )
                )
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Financials")
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    hideKeyboard()
                }
                .fontWeight(.semibold)
            }
        }
        .gesture(
            DragGesture()
                .onEnded { value in
                    if value.translation.height > 50 {
                        hideKeyboard()
                    }
                }
        )
        .onAppear {
            loadFinancials()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSManagedObjectContextDidSave)) { _ in
            DispatchQueue.main.async {
                loadFinancials()
            }
        }
        .alert("Financials Updated", isPresented: $showingAlert) {
            Button("OK") { }
        } message: {
            Text(alertMessage)
        }
    }

    // MARK: - Computed Bindings

    private var footTrafficBinding: Binding<Int> {
        Binding(
            get: { localFinancials?.footTrafficDaily ?? 0 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateFootTrafficDaily(newValue, notes: localFinancials?.footTrafficDailyNotes ?? "")
                if let generalMetrics = location.generalMetrics {
                    let newRating = getFootTrafficRating(from: newValue)
                    generalMetrics.updateRating(for: .footTraffic, rating: newRating)
                }
                onDataChanged()
            }
        )
    }

    private var capturePctBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.capturePct ?? 0.05 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateCapturePct(newValue, notes: localFinancials?.capturePctNotes ?? "")
                onDataChanged()
            }
        )
    }

    private var daysBinding: Binding<Int> {
        Binding(
            get: { localFinancials?.days ?? 30 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateDays(newValue, notes: localFinancials?.daysNotes ?? "")
                onDataChanged()
            }
        )
    }

    private var avgTicketBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.avgTicket ?? 2.50 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateAvgTicket(newValue, notes: localFinancials?.avgTicketNotes ?? "")
                onDataChanged()
            }
        )
    }

    private var cogsBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.cogs ?? 0.75 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateCogs(newValue, notes: localFinancials?.cogsNotes ?? "")
                onDataChanged()
            }
        )
    }

    private var variableCostsBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.variableCosts ?? 0.25 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateVariableCosts(newValue, notes: localFinancials?.variableCostsNotes ?? "")
                onDataChanged()
            }
        )
    }

    private var routeVisitCostBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.routeVisitCost ?? 50.0 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateRouteVisitCost(newValue, notes: localFinancials?.routeVisitCostNotes ?? "")
                onDataChanged()
            }
        )
    }

    private var routeVisitsBinding: Binding<Int> {
        Binding(
            get: { localFinancials?.routeVisits ?? 4 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateRouteVisits(newValue, notes: localFinancials?.routeVisitsNotes ?? "")
                onDataChanged()
            }
        )
    }

    private var commissionPctBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.commissionPct ?? 0.15 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateCommissionPct(newValue, notes: localFinancials?.commissionPctNotes ?? "")
                onDataChanged()
            }
        )
    }

    private var capexBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.capex ?? 0.0 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateCapex(newValue, notes: localFinancials?.capexNotes ?? "")
                onDataChanged()
            }
        )
    }

    private var machineLeasingBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.machineLeasingMonthly ?? 0.0 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateMachineLeasingMonthly(newValue, notes: localFinancials?.machineLeasingMonthlyNotes ?? "")
                onDataChanged()
            }
        )
    }

    private var otherMonthlyCostsBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.otherMonthlyCosts ?? 0.0 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateOtherMonthlyCosts(newValue, notes: localFinancials?.otherMonthlyCostsNotes ?? "")
                onDataChanged()
            }
        )
    }

    // MARK: - Calculated Values

    private var calculatedTxDay: Double {
        guard let footTraffic = localFinancials?.footTrafficDaily else { return 0.0 }
        let capturePct = localFinancials?.capturePct ?? 0.05
        return Double(footTraffic) * capturePct
    }

    private var calculatedGrossMonthly: Double {
        let avgTicket = localFinancials?.avgTicket ?? 2.50
        let days = Double(localFinancials?.days ?? 30)
        return avgTicket * calculatedTxDay * days
    }

    private var calculatedProductCostsMonthly: Double {
        let cogs = localFinancials?.cogs ?? 0.75
        let variableCosts = localFinancials?.variableCosts ?? 0.25
        let days = Double(localFinancials?.days ?? 30)
        return (cogs + variableCosts) * calculatedTxDay * days
    }

    private var calculatedRouteCostsMonthly: Double {
        let routeVisitCost = localFinancials?.routeVisitCost ?? 50.0
        let routeVisits = Double(localFinancials?.routeVisits ?? 4)
        return routeVisitCost * routeVisits
    }

    private var calculatedCommissionMonthly: Double {
        let commissionPct = localFinancials?.commissionPct ?? 0.15
        return commissionPct * calculatedGrossMonthly
    }

    private var calculatedNetMonthly: Double {
        let leasing = localFinancials?.machineLeasingMonthly ?? 0.0
        let other = localFinancials?.otherMonthlyCosts ?? 0.0
        return calculatedGrossMonthly - calculatedProductCostsMonthly - calculatedRouteCostsMonthly - calculatedCommissionMonthly - leasing - other
    }

    private var calculatedPerVendMarginPct: Double {
        let avgTicket = localFinancials?.avgTicket ?? 2.50
        let commissionPct = localFinancials?.commissionPct ?? 0.15
        let cogs = localFinancials?.cogs ?? 0.75
        let variableCosts = localFinancials?.variableCosts ?? 0.25
        guard avgTicket > 0 else { return 0.0 }
        return (avgTicket * (1 - commissionPct) - (cogs + variableCosts)) / avgTicket
    }

    private var calculatedBreakevenTxDay: Double {
        let days = Double(localFinancials?.days ?? 30)
        let avgTicket = localFinancials?.avgTicket ?? 2.50
        let commissionPct = localFinancials?.commissionPct ?? 0.15
        let cogs = localFinancials?.cogs ?? 0.75
        let variableCosts = localFinancials?.variableCosts ?? 0.25
        let leasing = localFinancials?.machineLeasingMonthly ?? 0.0
        let other = localFinancials?.otherMonthlyCosts ?? 0.0
        let denominator = days * (avgTicket * (1 - commissionPct) - (cogs + variableCosts))
        guard denominator > 0 else { return 0.0 }
        return (calculatedRouteCostsMonthly + leasing + other) / denominator
    }

    private var calculatedPaybackMonths: Double {
        let capex = localFinancials?.capex ?? 0.0
        let net = max(calculatedNetMonthly, 0.01)
        return capex / net
    }

    private var calculatedCapex: Double {
        return localFinancials?.capex ?? 0.0
    }

    // MARK: - Helper Methods

    private func getFootTrafficFloorValue(from rating: Int) -> Int {
        switch rating {
        case 1: return 1
        case 2: return 100
        case 3: return 200
        case 4: return 350
        case 5: return 500
        default: return 100
        }
    }

    private func getFootTrafficRating(from value: Int) -> Int {
        switch value {
        case 0..<100: return 1
        case 100..<200: return 2
        case 200..<350: return 3
        case 350..<500: return 4
        case 500...: return 5
        default: return 1
        }
    }

    private func ensureFinancialsExist() {
        if localFinancials == nil {
            localFinancials = Financials()
            if let rating = location.generalMetrics?.footTrafficRating, rating > 0 {
                localFinancials?.footTrafficDaily = getFootTrafficFloorValue(from: rating)
            }
        } else if localFinancials?.footTrafficDaily == 0 {
            if let rating = location.generalMetrics?.footTrafficRating, rating > 0 {
                localFinancials?.footTrafficDaily = getFootTrafficFloorValue(from: rating)
            }
        }
    }

    private func loadFinancials() {
        localFinancials = location.financials
        if localFinancials?.footTrafficDaily == nil || localFinancials?.footTrafficDaily == 0 {
            if let rating = location.generalMetrics?.footTrafficRating, rating > 0 {
                localFinancials?.footTrafficDaily = getFootTrafficFloorValue(from: rating)
            }
        }
    }

    private func updateFinancials() {
        guard let financials = localFinancials else { return }
        location.financials = financials
        Task {
            do {
                try await saveFinancials()
                await MainActor.run {
                    onDataChanged()
                    alertMessage = "Financials updated successfully"
                    showingAlert = true
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to update financials: \(error.localizedDescription)"
                    showingAlert = true
                }
            }
        }
    }

    private func saveFinancials() async throws {
        DebugLog.log("Financials updated: \(String(describing: localFinancials))")
    }

    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

// MARK: - Financial Section Card

private struct FinancialSectionCard<Content: View>: View {
    let title: String
    let icon: String
    let accentColor: Color
    let content: Content

    init(
        title: String,
        icon: String,
        accentColor: Color,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.icon = icon
        self.accentColor = accentColor
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ZStack {
                    LinearGradient(
                        gradient: Gradient(colors: [accentColor, accentColor.opacity(0.72)]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .frame(width: 34, height: 34)

                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                }

                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Spacer()
            }

            content
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.systemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(accentColor.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: accentColor.opacity(0.07), radius: 10, x: 0, y: 3)
    }
}

// MARK: - Preview

struct FinancialsView_Previews: PreviewProvider {
    static var previews: some View {
        if let (container, location) = makePreviewData() {
            FinancialsView(location: location, onDataChanged: {})
                .modelContainer(container)
                .environmentObject(SharedModelContext.shared)
        } else {
            Text("Preview unavailable")
        }
    }

    private static func makePreviewData() -> (ModelContainer, Location)? {
        guard let container = PreviewModelContainer.make() else { return nil }
        let context = container.mainContext
        let locationType = LocationType(type: .office)
        let location = Location(name: "Sample Office", address: "123 Main St", comment: "Test location", locationType: locationType)
        location.generalMetrics = GeneralMetrics(footTrafficDaily: 200)
        location.financials = Financials()
        context.insert(location)
        return (container, location)
    }
}
