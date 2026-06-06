import Foundation

// MARK: - Business Context

/// A structured snapshot of all dashboard metrics used as the data context
/// for AI insight generation. Assembled from multiple API endpoints before
/// being passed to Apple Foundation Models or the rule-based fallback.
struct BusinessContext {

    // MARK: Revenue Metrics

    let totalRevenue: Double
    let totalOrders: Int
    let averageOrderValue: Double

    // MARK: Monthly Trend

    /// Monthly revenue data points, sorted chronologically.
    let monthlyRevenue: [MonthRevenue]

    /// Month-over-month revenue change as a percentage.
    /// `nil` if fewer than 2 months of data are available.
    let revenueChangePercent: Double?

    // MARK: Top Products (up to 5)

    let topProducts: [ProductSummary]

    // MARK: Top Categories (all)

    let topCategories: [CategorySummary]

    // MARK: Top Customers (up to 5)

    let topCustomers: [CustomerSummary]

    // MARK: Data Quality (from ETL log)

    /// `nil` if no ETL log is available yet.
    let dataQuality: DataQualitySummary?

    // MARK: Explicit Limitations

    /// Data that is NOT available in the current dataset.
    let unavailableData: [String]

    /// Whether the context contains enough data to generate insights.
    var hasData: Bool {
        totalOrders > 0
    }
}


// MARK: - Supporting Types

struct MonthRevenue {
    let month: String    // e.g. "2024-01"
    let revenue: Double
    let orders: Int
}

struct ProductSummary {
    let name: String
    let revenue: Double
    let quantity: Int
}

struct CategorySummary {
    let name: String
    let revenue: Double
}

struct CustomerSummary {
    let name: String
    let orders: Int
    let spent: Double
}

struct DataQualitySummary {
    let totalExtracted: Int       // sum of orders + products + customers extracted
    let ordersExtracted: Int
    let productsExtracted: Int
    let customersExtracted: Int
    let duplicatesRemoved: Int
    let cancelledFiltered: Int
    let invalidExcluded: Int
    let finalLoaded: Int
    let status: String
    let runTimestamp: String
}


// MARK: - Formatted String Serializer

extension BusinessContext {

    /// Produces a compact, human-readable string representation of the
    /// business context for injection into an AI prompt.
    func toFormattedString() -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = 2

        func currency(_ v: Double) -> String {
            formatter.string(from: NSNumber(value: v)) ?? String(format: "$%.2f", v)
        }

        var lines: [String] = []

        lines.append("=== DASHBOARD DATA ===")
        lines.append("Total Revenue: \(currency(totalRevenue))")
        lines.append("Total Orders: \(totalOrders)")
        lines.append("Average Order Value: \(currency(averageOrderValue))")

        // Monthly trend
        if !monthlyRevenue.isEmpty {
            lines.append("")
            lines.append("Monthly Revenue:")
            for m in monthlyRevenue {
                lines.append("- \(m.month): \(currency(m.revenue)) (\(m.orders) orders)")
            }
            if let change = revenueChangePercent {
                let sign = change >= 0 ? "+" : ""
                lines.append("Revenue change (latest vs previous): \(sign)\(String(format: "%.1f", change))%")
            }
        }

        // Top products
        if !topProducts.isEmpty {
            lines.append("")
            lines.append("Top Products:")
            for (i, p) in topProducts.enumerated() {
                lines.append("\(i + 1). \(p.name) — \(currency(p.revenue)) (\(p.quantity) units)")
            }
        }

        // Top categories
        if !topCategories.isEmpty {
            lines.append("")
            lines.append("Top Categories:")
            for (i, c) in topCategories.enumerated() {
                lines.append("\(i + 1). \(c.name) — \(currency(c.revenue))")
            }
        }

        // Top customers
        if !topCustomers.isEmpty {
            lines.append("")
            lines.append("Top Customers:")
            for (i, cu) in topCustomers.enumerated() {
                lines.append("\(i + 1). \(cu.name) — \(cu.orders) orders, \(currency(cu.spent)) spent")
            }
        }

        // Data quality
        if let dq = dataQuality {
            lines.append("")
            lines.append("Data Quality (ETL):")
            lines.append("- Orders extracted: \(dq.ordersExtracted)")
            lines.append("- Products extracted: \(dq.productsExtracted)")
            lines.append("- Customers extracted: \(dq.customersExtracted)")
            lines.append("- Duplicates removed: \(dq.duplicatesRemoved)")
            lines.append("- Cancelled filtered: \(dq.cancelledFiltered)")
            lines.append("- Invalid excluded: \(dq.invalidExcluded)")
            lines.append("- Final loaded: \(dq.finalLoaded)")
            lines.append("- Status: \(dq.status)")
            lines.append("- Run: \(dq.runTimestamp)")
        }

        // Unavailable data
        if !unavailableData.isEmpty {
            lines.append("")
            lines.append("UNAVAILABLE DATA: \(unavailableData.joined(separator: ", "))")
        }

        return lines.joined(separator: "\n")
    }
}
