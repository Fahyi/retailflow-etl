import Foundation

/// ViewModel for the Dashboard screen.
///
/// Fetches all dashboard data from the FastAPI backend in parallel,
/// then generates a business insight via GET /dashboard/ai-insight.
/// The backend handles provider selection and rule-based fallback.
@MainActor
class DashboardViewModel: ObservableObject {


    @Published var summary: DashboardSummary?
    @Published var salesByMonth: [SalesByMonth] = []
    @Published var salesByCategory: [SalesByCategory] = []
    @Published var salesByProduct: [SalesByProduct] = []
    @Published var topCustomers: [TopCustomer] = []

    @Published var isLoading = false
    @Published var errorMessage: String?

    @Published var insightText: String?
    @Published var insightSourceLabel: String?
    @Published var isLoadingInsight = false


    var hasData: Bool {
        summary != nil && (summary?.total_orders ?? 0) > 0
    }

    var top5Products: [SalesByProduct] { Array(salesByProduct.prefix(5)) }
    var top5Customers: [TopCustomer]   { Array(topCustomers.prefix(5)) }

    var insightIsAI: Bool {
        insightSourceLabel == "Apple Foundation Models"
    }


    func formatCurrency(_ value: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = "USD"
        f.maximumFractionDigits = 2
        return f.string(from: NSNumber(value: value)) ?? "$\(value)"
    }

    func formatCompactCurrency(_ value: Double) -> String {
        if value >= 1_000_000 { return String(format: "$%.1fM", value / 1_000_000) }
        if value >= 1_000     { return String(format: "$%.1fK", value / 1_000) }
        return formatCurrency(value)
    }

    func formatNumber(_ value: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = ","
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }


    func fetchAll() {
        isLoading = true
        errorMessage = nil

        Task {
            do {
                async let summaryResult  = APIService.shared.getDashboardSummary()
                async let monthResult    = APIService.shared.getSalesByMonth()
                async let categoryResult = APIService.shared.getSalesByCategory()
                async let productResult  = APIService.shared.getSalesByProduct()
                async let customerResult = APIService.shared.getTopCustomers()

                let (s, m, c, p, cu) = try await (
                    summaryResult, monthResult, categoryResult, productResult, customerResult
                )

                self.summary        = s
                self.salesByMonth   = m
                self.salesByCategory = c
                self.salesByProduct = p
                self.topCustomers   = cu
            } catch {
                self.errorMessage = error.localizedDescription
            }

            self.isLoading = false

            if self.errorMessage == nil {
                self.fetchInsight()
            }
        }
    }


    func fetchInsight() {
        isLoadingInsight = true
        insightText = nil
        insightSourceLabel = nil

        Task {
            let contextStr = "Revenue: \(self.summary?.total_revenue ?? 0). Orders: \(self.summary?.total_orders ?? 0). Top Product: \(self.top5Products.first?.product_name ?? "None")."
            
            do {
                self.insightText = try await FoundationModelService.shared.generateInsight(context: contextStr)
                self.insightSourceLabel = "Apple Foundation Models"
            } catch {
                if let sum = self.summary {
                    self.insightText = await RuleBasedFallbackService.shared.generateInsight(
                        summary: sum,
                        topProduct: self.top5Products.first,
                        topCategory: self.salesByCategory.first
                    )
                    self.insightSourceLabel = "Rule-Based Fallback"
                }
            }
            self.isLoadingInsight = false
        }
    }

    func regenerateInsight() {
        fetchInsight()
    }
}
