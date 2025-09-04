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
            VStack(spacing: 20) {
                // Traffic & Conversion Section
                MetricsSectionCard(
                    title: "Traffic & Conversion",
                    icon: "person.3.fill",
                    iconColor: .blue
                ) {
                    VStack(spacing: 16) {
                        FinancialIntegerInputField(
                            title: "Daily Foot Traffic",
                            placeholder: "100",
                            value: footTrafficBinding,
                            notes: localFinancials?.footTrafficDailyNotes
                        )
                        
                        FinancialInputField(
                            title: "Capture Rate",
                            placeholder: "0.05",
                            value: capturePctBinding,
                            format: .percentage,
                            notes: localFinancials?.capturePctNotes
                        )
                    }
                }
                
                // Transaction Metrics Section
                MetricsSectionCard(
                    title: "Transaction Metrics",
                    icon: "creditcard.fill",
                    iconColor: .green
                ) {
                    VStack(spacing: 16) {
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
                
                // Cost Metrics Section
                MetricsSectionCard(
                    title: "Cost Metrics",
                    icon: "dollarsign.circle.fill",
                    iconColor: .red
                ) {
                    VStack(spacing: 16) {
                        FinancialInputField(
                            title: "COGS per Vend",
                            placeholder: "0.75",
                            value: cogsBinding,
                            format: .currency,
                            notes: localFinancials?.cogsNotes
                        )
                        
                        FinancialInputField(
                            title: "Variable Costs per Vend",
                            placeholder: "0.25",
                            value: variableCostsBinding,
                            format: .currency,
                            notes: localFinancials?.variableCostsNotes
                        )
                    }
                }
                
                // Route Metrics Section
                MetricsSectionCard(
                    title: "Route Metrics",
                    icon: "car.fill",
                    iconColor: .orange
                ) {
                    VStack(spacing: 16) {
                        FinancialInputField(
                            title: "Route Visit Cost",
                            placeholder: "50.00",
                            value: routeVisitCostBinding,
                            format: .currency,
                            notes: localFinancials?.routeVisitCostNotes
                        )
                        
                        FinancialIntegerInputField(
                            title: "Visits per Month",
                            placeholder: "4",
                            value: routeVisitsBinding,
                            notes: localFinancials?.routeVisitsNotes
                        )
                    }
                }
                
                // Financial Terms Section
                MetricsSectionCard(
                    title: "Financial Terms",
                    icon: "handshake.fill",
                    iconColor: .purple
                ) {
                    VStack(spacing: 16) {
                        FinancialInputField(
                            title: "Host Commission",
                            placeholder: "0.15",
                            value: commissionPctBinding,
                            format: .percentage,
                            notes: localFinancials?.commissionPctNotes
                        )
                        
                        FinancialInputField(
                            title: "CAPEX (Equipment)",
                            placeholder: "0.00",
                            value: capexBinding,
                            format: .currency,
                            notes: localFinancials?.capexNotes
                        )
                    }
                }
                
                // Calculated Results Section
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
            .padding(.top, 20)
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
            // Refresh financials when data changes (including general metrics updates)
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
            get: { localFinancials?.footTrafficDaily ?? 0 }, // Use 0 instead of 100 for unknown state
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateFootTrafficDaily(newValue, notes: localFinancials?.footTrafficDailyNotes ?? "")
                
                // Sync back to general metrics - update the foot traffic rating
                if let generalMetrics = location.generalMetrics {
                    let newRating = getFootTrafficRating(from: newValue)
                    generalMetrics.updateRating(for: .footTraffic, rating: newRating)
                }
                
                // Notify parent view that data has changed
                onDataChanged()
                
                // Don't call updateFinancials() immediately - let user finish editing
            }
        )
    }
    
    private var capturePctBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.capturePct ?? 0.05 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateCapturePct(newValue, notes: localFinancials?.capturePctNotes ?? "")
                // Notify parent view that data has changed
                onDataChanged()
                // Don't call updateFinancials() immediately - let user finish editing
            }
        )
    }
    
    private var daysBinding: Binding<Int> {
        Binding(
            get: { localFinancials?.days ?? 30 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateDays(newValue, notes: localFinancials?.daysNotes ?? "")
                // Notify parent view that data has changed
                onDataChanged()
                // Don't call updateFinancials() immediately - let user finish editing
            }
        )
    }
    
    private var avgTicketBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.avgTicket ?? 2.50 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateAvgTicket(newValue, notes: localFinancials?.avgTicketNotes ?? "")
                // Notify parent view that data has changed
                onDataChanged()
                // Don't call updateFinancials() immediately - let user finish editing
            }
        )
    }
    
    private var cogsBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.cogs ?? 0.75 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateCogs(newValue, notes: localFinancials?.cogsNotes ?? "")
                // Notify parent view that data has changed
                onDataChanged()
                // Don't call updateFinancials() immediately - let user finish editing
            }
        )
    }
    
    private var variableCostsBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.variableCosts ?? 0.25 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateVariableCosts(newValue, notes: localFinancials?.variableCostsNotes ?? "")
                // Notify parent view that data has changed
                onDataChanged()
                // Don't call updateFinancials() immediately - let user finish editing
            }
        )
    }
    
    private var routeVisitCostBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.routeVisitCost ?? 50.0 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateRouteVisitCost(newValue, notes: localFinancials?.routeVisitCostNotes ?? "")
                // Notify parent view that data has changed
                onDataChanged()
                // Don't call updateFinancials() immediately - let user finish editing
            }
        )
    }
    
    private var routeVisitsBinding: Binding<Int> {
        Binding(
            get: { localFinancials?.routeVisits ?? 4 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateRouteVisits(newValue, notes: localFinancials?.routeVisitsNotes ?? "")
                // Notify parent view that data has changed
                onDataChanged()
                // Don't call updateFinancials() immediately - let user finish editing
            }
        )
    }
    
    private var commissionPctBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.commissionPct ?? 0.15 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateCommissionPct(newValue, notes: localFinancials?.commissionPctNotes ?? "")
                // Notify parent view that data has changed
                onDataChanged()
                // Don't call updateFinancials() immediately - let user finish editing
            }
        )
    }
    
    private var capexBinding: Binding<Double> {
        Binding(
            get: { localFinancials?.capex ?? 0.0 },
            set: { newValue in
                ensureFinancialsExist()
                localFinancials?.updateCapex(newValue, notes: localFinancials?.capexNotes ?? "")
                // Notify parent view that data has changed
                onDataChanged()
                // Don't call updateFinancials() immediately - let user finish editing
            }
        )
    }
    
    // MARK: - Calculated Values
    
    private var calculatedTxDay: Double {
        guard let footTraffic = localFinancials?.footTrafficDaily else {
            return 0.0 // Return 0 if foot traffic is unknown
        }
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
        return calculatedGrossMonthly - calculatedProductCostsMonthly - calculatedRouteCostsMonthly - calculatedCommissionMonthly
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
        
        let denominator = days * (avgTicket * (1 - commissionPct) - (cogs + variableCosts))
        guard denominator > 0 else { return 0.0 }
        return calculatedRouteCostsMonthly / denominator
    }
    
    private var calculatedPaybackMonths: Double {
        let capex = localFinancials?.capex ?? 0.0
        let net = max(calculatedNetMonthly, 0.01) // Prevent division by zero
        return capex / net
    }
    
    private var calculatedCapex: Double {
        return localFinancials?.capex ?? 0.0
    }
    
    // MARK: - Helper Methods
    
    /// Converts foot traffic rating (1-5) to the floor value of the corresponding range
    private func getFootTrafficFloorValue(from rating: Int) -> Int {
        switch rating {
        case 1: return 1      // < 100 -> use 1 as floor
        case 2: return 100    // 100-200 -> use 100 as floor
        case 3: return 200    // 200-350 -> use 200 as floor
        case 4: return 350    // 350-500 -> use 350 as floor
        case 5: return 500    // > 500 -> use 500 as floor
        default: return 100   // Default fallback
        }
    }
    
    /// Converts foot traffic value back to the corresponding rating (1-5)
    private func getFootTrafficRating(from value: Int) -> Int {
        switch value {
        case 0..<100: return 1      // < 100
        case 100..<200: return 2    // 100-200
        case 200..<350: return 3    // 200-350
        case 350..<500: return 4    // 350-500
        case 500...: return 5       // > 500
        default: return 1           // Default fallback
        }
    }
    
    private func ensureFinancialsExist() {
        if localFinancials == nil {
            localFinancials = Financials()
            // Set foot traffic from general metrics rating if available, otherwise leave as nil (unknown)
            if let rating = location.generalMetrics?.footTrafficRating, rating > 0 {
                localFinancials?.footTrafficDaily = getFootTrafficFloorValue(from: rating)
            }
            // Don't set a default value - leave as nil for unknown state
        } else if localFinancials?.footTrafficDaily == 0 {
            // If financials exist but foot traffic is still default, update it from rating
            if let rating = location.generalMetrics?.footTrafficRating, rating > 0 {
                localFinancials?.footTrafficDaily = getFootTrafficFloorValue(from: rating)
            }
            // Don't set a default value - leave as nil for unknown state
        }
    }
    
    private func loadFinancials() {
        localFinancials = location.financials
        
        // Initialize foot traffic from general metrics rating if not already set or if it's still the default value (0)
        if localFinancials?.footTrafficDaily == nil || localFinancials?.footTrafficDaily == 0 {
            if let rating = location.generalMetrics?.footTrafficRating, rating > 0 {
                localFinancials?.footTrafficDaily = getFootTrafficFloorValue(from: rating)
            }
            // Don't set a default value - leave as nil for unknown state
        }
    }
    
    private func updateFinancials() {
        guard let financials = localFinancials else { return }
        
        // Update the location's financials
        location.financials = financials
        
        // Save changes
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
        // This would typically save to your storage service
        // For now, we'll just update the local model
        print("Financials updated: \(String(describing: localFinancials))")
    }
    
    private func formatCurrency(_ value: Double) -> String {
        return String(format: "$%.2f", value)
    }
    
    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

struct FinancialsView_Previews: PreviewProvider {
    static var previews: some View {
        let context = try! ModelContainer(for: Location.self, LocationType.self, OfficeMetrics.self, GeneralMetrics.self, Financials.self, Scorecard.self, User.self, MetricDefinition.self, MetricInstance.self, LocationMetrics.self).mainContext
        
        let locationType = LocationType(type: .office)
        let location = Location(name: "Sample Office", address: "123 Main St", comment: "Test location", locationType: locationType)
        
        let generalMetrics = GeneralMetrics(footTrafficDaily: 200)
        location.generalMetrics = generalMetrics
        
        let financials = Financials()
        location.financials = financials
        
        // Insert into context
        context.insert(location)
        
        return FinancialsView(location: location, onDataChanged: {})
            .environmentObject(SharedModelContext.shared)
    }
}
