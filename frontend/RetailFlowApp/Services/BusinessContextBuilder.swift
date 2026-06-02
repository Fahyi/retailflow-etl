import Foundation

/// Fetches all required API endpoints and assembles a `BusinessContext`
/// for use by the assistant and dashboard insight features.
actor BusinessContextBuilder {

    static let shared = BusinessContextBuilder()

    private init() {}

    /// The standard list of data that is NOT available in the current dataset.
    private let unavailableData = [
        "cost/COGS",
        "profit margins",
        "inventory levels",
        "shipping costs",
        "tax data",
        "supplier info",
        "ad spend",
        "customer demographics",
    ]

    /// Build a complete `BusinessContext` from the backend API.
    /// Fetches all 6 endpoints concurrently. Individual endpoint failures
    /// are handled gracefully — missing data results in empty arrays.
    func build() async -> BusinessContext {
        async let summaryResult = fetchSummary()
        async let monthlyResult = fetchMonthly()
        async let productsResult = fetchProducts()
        async let categoriesResult = fetchCategories()
        async let customersResult = fetchCustomers()
        async let etlLogResult = fetchETLLog()

        let summary = await summaryResult
        let monthly = await monthlyResult
        let products = await productsResult
        let categories = await categoriesResult
        let customers = await customersResult
        let etlLog = await etlLogResult

        // Calculate month-over-month change
        let revenueChange = calculateRevenueChange(monthly: monthly)

        return BusinessContext(
            totalRevenue: summary?.total_revenue ?? 0,
            totalOrders: summary?.total_orders ?? 0,
            averageOrderValue: summary?.average_order_value ?? 0,
            monthlyRevenue: monthly.map { MonthRevenue(month: $0.year_month, revenue: $0.total_revenue, orders: $0.order_count) },
            revenueChangePercent: revenueChange,
            topProducts: Array(products.prefix(5)).map { ProductSummary(name: $0.product_name, revenue: $0.total_revenue, quantity: $0.total_quantity) },
            topCategories: categories.map { CategorySummary(name: $0.category, revenue: $0.total_revenue) },
            topCustomers: Array(customers.prefix(5)).map { CustomerSummary(name: $0.customer_name, orders: $0.order_count, spent: $0.total_spent) },
            dataQuality: etlLog.map { log in
                DataQualitySummary(
                    totalExtracted: log.orders_extracted + log.products_extracted + log.customers_extracted,
                    ordersExtracted: log.orders_extracted,
                    productsExtracted: log.products_extracted,
                    customersExtracted: log.customers_extracted,
                    duplicatesRemoved: log.duplicates_removed,
                    cancelledFiltered: log.cancelled_filtered,
                    invalidExcluded: log.invalid_rows,
                    finalLoaded: log.final_loaded,
                    status: log.status,
                    runTimestamp: log.run_timestamp
                )
            },
            unavailableData: unavailableData
        )
    }


    // MARK: - Private Fetchers

    private func fetchSummary() async -> DashboardSummary? {
        try? await APIService.shared.getDashboardSummary()
    }

    private func fetchMonthly() async -> [SalesByMonth] {
        (try? await APIService.shared.getSalesByMonth()) ?? []
    }

    private func fetchProducts() async -> [SalesByProduct] {
        (try? await APIService.shared.getSalesByProduct()) ?? []
    }

    private func fetchCategories() async -> [SalesByCategory] {
        (try? await APIService.shared.getSalesByCategory()) ?? []
    }

    private func fetchCustomers() async -> [TopCustomer] {
        (try? await APIService.shared.getTopCustomers()) ?? []
    }

    private func fetchETLLog() async -> ETLLogResponse? {
        try? await APIService.shared.getETLLog()
    }


    // MARK: - Revenue Change Calculation

    /// Calculate month-over-month revenue change percentage.
    /// Returns `nil` if fewer than 2 months of data exist.
    private func calculateRevenueChange(monthly: [SalesByMonth]) -> Double? {
        guard monthly.count >= 2 else { return nil }
        let latest = monthly[monthly.count - 1].total_revenue
        let previous = monthly[monthly.count - 2].total_revenue
        guard previous > 0 else { return nil }
        return ((latest - previous) / previous) * 100.0
    }
}
