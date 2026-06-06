import Foundation

/// Generates deterministic, data-grounded insight text for each
/// `AssistantTopic` when Apple Foundation Models are unavailable.
///
/// All responses are labeled as "Summary" (not "AI") to avoid
/// misleading users about the source of the insight.
actor RuleBasedFallbackService {

    static let shared = RuleBasedFallbackService()

    private init() {}

    /// Generate insight text for the given topic using rule-based templates.
    func generateInsight(topic: AssistantTopic, context: BusinessContext) -> String {
        switch topic {
        case .salesSummary:       return salesSummary(context)
        case .topProducts:        return topProducts(context)
        case .monthlyTrend:       return monthlyTrend(context)
        case .topCustomers:       return topCustomers(context)
        case .categoryPerformance: return categoryPerformance(context)
        case .dataQuality:        return dataQuality(context)
        case .whatToFocus:        return whatToFocus(context)
        }
    }

    /// Generate a brief dashboard insight summary (for the Dashboard tab).
    func generateDashboardInsight(context: BusinessContext) -> String {
        var lines: [String] = []

        lines.append(
            "Your store recorded \(context.totalOrders) orders " +
            "with total revenue of \(currency(context.totalRevenue)). " +
            "Average order value is \(currency(context.averageOrderValue))."
        )

        if let top = context.topProducts.first {
            lines.append(
                "Your best-selling product is '\(top.name)' " +
                "with \(currency(top.revenue)) in revenue."
            )
        }

        if let topCat = context.topCategories.first {
            lines.append("Your top category is '\(topCat.name)'.")
        }

        if let change = context.revenueChangePercent {
            let direction = change >= 0 ? "increased" : "decreased"
            lines.append(
                "Compared to the previous month, revenue \(direction) " +
                "by \(String(format: "%.1f", abs(change)))%."
            )
        }

        return lines.joined(separator: " ")
    }


    // MARK: - Per-Topic Generators

    private func salesSummary(_ ctx: BusinessContext) -> String {
        var lines: [String] = []

        lines.append(
            "Your store has generated \(currency(ctx.totalRevenue)) in total revenue " +
            "across \(ctx.totalOrders) orders. " +
            "The average order value is \(currency(ctx.averageOrderValue))."
        )

        if let change = ctx.revenueChangePercent {
            let direction = change >= 0 ? "grew" : "declined"
            lines.append(
                "Compared to the previous month, revenue \(direction) " +
                "by \(String(format: "%.1f", abs(change)))%."
            )
        } else if ctx.monthlyRevenue.count == 1 {
            lines.append(
                "Only one month of data is available (\(ctx.monthlyRevenue[0].month)), " +
                "so month-over-month comparison is not yet possible."
            )
        }

        // Recommendation
        if ctx.averageOrderValue > 0 && ctx.totalOrders > 0 {
            if ctx.averageOrderValue < 30 {
                lines.append(
                    "Recommendation: Consider bundling products or offering free shipping " +
                    "thresholds to increase the average order value."
                )
            } else {
                lines.append(
                    "Recommendation: Maintain your current pricing strategy and consider " +
                    "promoting your top-performing products to sustain revenue growth."
                )
            }
        }

        return lines.joined(separator: "\n\n")
    }

    private func topProducts(_ ctx: BusinessContext) -> String {
        guard !ctx.topProducts.isEmpty else {
            return "No product data is available yet."
        }

        var lines: [String] = []

        let top = ctx.topProducts
        let topLine = top.prefix(3).map { "'\($0.name)' (\(currency($0.revenue)))" }
        lines.append(
            "Your top products by revenue are: \(topLine.joined(separator: ", "))."
        )

        if let best = top.first {
            let sharePercent = ctx.totalRevenue > 0
                ? (best.revenue / ctx.totalRevenue) * 100
                : 0
            lines.append(
                "'\(best.name)' is your best seller, contributing " +
                "\(String(format: "%.1f", sharePercent))% of total revenue " +
                "with \(best.quantity) units sold."
            )
        }

        if top.count >= 2 {
            let gap = top[0].revenue - top[1].revenue
            lines.append(
                "Recommendation: '\(top[0].name)' leads '\(top[1].name)' by " +
                "\(currency(gap)). Consider promoting '\(top[1].name)' to close the gap, " +
                "or doubling down on '\(top[0].name)' to maximize returns."
            )
        }

        return lines.joined(separator: "\n\n")
    }

    private func monthlyTrend(_ ctx: BusinessContext) -> String {
        guard !ctx.monthlyRevenue.isEmpty else {
            return "No monthly revenue data is available yet."
        }

        var lines: [String] = []

        let months = ctx.monthlyRevenue
        if months.count == 1 {
            let m = months[0]
            lines.append(
                "You have one month of data: \(m.month) with " +
                "\(currency(m.revenue)) in revenue from \(m.orders) orders."
            )
            lines.append("More months of data are needed to identify a trend.")
        } else {
            let first = months.first!
            let last = months.last!

            if let change = ctx.revenueChangePercent {
                let trend = change >= 0 ? "an upward" : "a downward"
                lines.append(
                    "Your revenue shows \(trend) trend. " +
                    "From \(first.month) (\(currency(first.revenue))) to \(last.month) " +
                    "(\(currency(last.revenue))), the latest month-over-month change was " +
                    "\(change >= 0 ? "+" : "")\(String(format: "%.1f", change))%."
                )
            }

            // Find best and worst months
            if let best = months.max(by: { $0.revenue < $1.revenue }),
               let worst = months.min(by: { $0.revenue < $1.revenue }),
               best.month != worst.month {
                lines.append(
                    "Your strongest month was \(best.month) with \(currency(best.revenue)), " +
                    "while the weakest was \(worst.month) with \(currency(worst.revenue))."
                )
            }

            if let change = ctx.revenueChangePercent, change < 0 {
                lines.append(
                    "Recommendation: Revenue declined last month. Review recent marketing " +
                    "efforts and consider running a promotion to boost sales."
                )
            } else {
                lines.append(
                    "Recommendation: Revenue is trending positively. Consider scaling " +
                    "your current strategy and monitoring which products drive the growth."
                )
            }
        }

        return lines.joined(separator: "\n\n")
    }

    private func topCustomers(_ ctx: BusinessContext) -> String {
        guard !ctx.topCustomers.isEmpty else {
            return "No customer data is available yet."
        }

        var lines: [String] = []

        let custs = ctx.topCustomers
        let topLine = custs.prefix(3).map { "\($0.name) (\($0.orders) orders, \(currency($0.spent)))" }
        lines.append(
            "Your most active customers are: \(topLine.joined(separator: "; "))."
        )

        if let best = custs.first {
            let spendShare = ctx.totalRevenue > 0
                ? (best.spent / ctx.totalRevenue) * 100
                : 0
            lines.append(
                "\(best.name) is your top customer with \(best.orders) orders " +
                "totaling \(currency(best.spent)), representing " +
                "\(String(format: "%.1f", spendShare))% of total revenue."
            )
        }

        lines.append(
            "Recommendation: Consider reaching out to your top customers with " +
            "loyalty rewards or exclusive offers to maintain their engagement."
        )

        return lines.joined(separator: "\n\n")
    }

    private func categoryPerformance(_ ctx: BusinessContext) -> String {
        guard !ctx.topCategories.isEmpty else {
            return "No category data is available yet."
        }

        var lines: [String] = []

        let cats = ctx.topCategories
        let catLine = cats.map { "'\($0.name)' (\(currency($0.revenue)))" }
        lines.append(
            "Category performance breakdown: \(catLine.joined(separator: ", "))."
        )

        if let best = cats.first, cats.count >= 2 {
            let share = ctx.totalRevenue > 0
                ? (best.revenue / ctx.totalRevenue) * 100
                : 0
            let worst = cats.last!
            lines.append(
                "'\(best.name)' leads with \(String(format: "%.1f", share))% of total revenue. " +
                "'\(worst.name)' is the lowest-performing category at \(currency(worst.revenue))."
            )
        }

        if let weakest = cats.last, cats.count >= 2 {
            lines.append(
                "Recommendation: Consider reviewing your '\(weakest.name)' category — " +
                "it may benefit from better product selection, pricing adjustments, or targeted promotions."
            )
        } else if let only = cats.first {
            lines.append(
                "Recommendation: With only one category ('\(only.name)'), consider " +
                "diversifying your product range to reduce revenue concentration risk."
            )
        }

        return lines.joined(separator: "\n\n")
    }

    private func dataQuality(_ ctx: BusinessContext) -> String {
        guard let dq = ctx.dataQuality else {
            return "No ETL log data is available. Please run the ETL pipeline to see data quality information."
        }

        var lines: [String] = []

        lines.append(
            "ETL Pipeline Results (run: \(dq.runTimestamp), status: \(dq.status)):\n" +
            "• Orders extracted: \(dq.ordersExtracted)\n" +
            "• Products extracted: \(dq.productsExtracted)\n" +
            "• Customers extracted: \(dq.customersExtracted)"
        )

        let totalExcluded = dq.duplicatesRemoved + dq.cancelledFiltered + dq.invalidExcluded
        let retentionRate = dq.ordersExtracted > 0
            ? Double(dq.finalLoaded) / Double(dq.ordersExtracted) * 100
            : 0

        lines.append(
            "Data cleaning summary: \(totalExcluded) rows excluded " +
            "(\(dq.duplicatesRemoved) duplicates, \(dq.cancelledFiltered) cancelled, " +
            "\(dq.invalidExcluded) invalid). " +
            "\(dq.finalLoaded) clean rows loaded (\(String(format: "%.1f", retentionRate))% retention rate)."
        )

        if retentionRate >= 90 {
            lines.append("Data quality is good — over 90% of extracted data was retained after cleaning.")
        } else if retentionRate >= 70 {
            lines.append(
                "Recommendation: Data retention is moderate at \(String(format: "%.0f", retentionRate))%. " +
                "Review your source data for duplicates and invalid entries to improve quality."
            )
        } else {
            lines.append(
                "Recommendation: Data retention is low at \(String(format: "%.0f", retentionRate))%. " +
                "A significant portion of data was excluded. Check your CSV files for quality issues."
            )
        }

        return lines.joined(separator: "\n\n")
    }

    private func whatToFocus(_ ctx: BusinessContext) -> String {
        var lines: [String] = []

        // Find the key insight
        if let topProduct = ctx.topProducts.first {
            let share = ctx.totalRevenue > 0
                ? (topProduct.revenue / ctx.totalRevenue) * 100
                : 0

            if share > 30 {
                lines.append(
                    "Key Insight: '\(topProduct.name)' drives \(String(format: "%.0f", share))% " +
                    "of your total revenue. Your business is heavily dependent on this single product."
                )
                lines.append(
                    "Action: Diversify your product offerings to reduce concentration risk, " +
                    "while continuing to promote '\(topProduct.name)' as your flagship product."
                )
            } else {
                lines.append(
                    "Key Insight: Your revenue is distributed across multiple products, " +
                    "with '\(topProduct.name)' leading at \(currency(topProduct.revenue)) " +
                    "(\(String(format: "%.0f", share))% share)."
                )
            }
        }

        if let change = ctx.revenueChangePercent {
            if change < -10 {
                lines.append(
                    "Action: Revenue dropped \(String(format: "%.1f", abs(change)))% last month. " +
                    "Prioritize understanding the decline — check if key products lost momentum " +
                    "or if seasonal patterns are at play."
                )
            } else if change > 10 {
                lines.append(
                    "Action: Revenue grew \(String(format: "%.1f", change))% last month. " +
                    "Identify what drove this growth and replicate it."
                )
            } else {
                lines.append(
                    "Action: Revenue is relatively stable. Focus on increasing average order value " +
                    "(currently \(currency(ctx.averageOrderValue))) through upselling or bundling."
                )
            }
        } else if lines.isEmpty {
            lines.append(
                "With \(currency(ctx.totalRevenue)) in total revenue across \(ctx.totalOrders) orders, " +
                "your store is generating consistent sales."
            )
            lines.append(
                "Action: Focus on growing your customer base and promoting your top product " +
                "'\(ctx.topProducts.first?.name ?? "Unknown")' to drive revenue growth."
            )
        }

        return lines.joined(separator: "\n\n")
    }


    // MARK: - Formatting Helpers

    private func currency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "$%.2f", value)
    }
}
