import Foundation

/// Generates deterministic insights and answers based on dashboard data
/// when Apple Foundation Models are unavailable.
actor RuleBasedFallbackService {
    static let shared = RuleBasedFallbackService()
    
    private init() {}
    
    func generateInsight(summary: DashboardSummary, topProduct: SalesByProduct?, topCategory: SalesByCategory?) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        
        let rev = formatter.string(from: NSNumber(value: summary.total_revenue)) ?? "$\(summary.total_revenue)"
        let avg = formatter.string(from: NSNumber(value: summary.average_order_value)) ?? "$\(summary.average_order_value)"
        
        var insight = "Your total revenue is \(rev) across \(summary.total_orders) orders, with an average order value of \(avg)."
        
        if let p = topProduct {
            insight += " Your best-selling product is '\(p.product_name)'."
        }
        
        if let c = topCategory {
            insight += " Your top category is '\(c.category)'."
        }
        
        return insight
    }
    
    func chat(message: String, summary: DashboardSummary?, topProducts: [SalesByProduct], topCategories: [SalesByCategory]) -> String {
        let lower = message.lowercased()
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        
        if lower.contains("revenue") || lower.contains("make") || lower.contains("sales") {
            if let sum = summary {
                let rev = formatter.string(from: NSNumber(value: sum.total_revenue)) ?? "$\(sum.total_revenue)"
                return "Your total revenue is \(rev)."
            }
        }
        
        if lower.contains("product") || lower.contains("best-selling") || lower.contains("sell") {
            if let top = topProducts.first {
                let rev = formatter.string(from: NSNumber(value: top.total_revenue)) ?? "$\(top.total_revenue)"
                return "Your best-selling product is '\(top.product_name)' with \(rev) in sales."
            }
        }
        
        if lower.contains("category") {
            if let top = topCategories.first {
                let rev = formatter.string(from: NSNumber(value: top.total_revenue)) ?? "$\(top.total_revenue)"
                return "Your top performing category is '\(top.category)' with \(rev) in revenue."
            }
        }
        
        if lower.contains("order") {
            if let sum = summary {
                return "You have a total of \(sum.total_orders) orders."
            }
        }
        
        return "Based on your data, your top product is \(topProducts.first?.product_name ?? "unknown"). Try asking about your total revenue, best selling products, or categories."
    }
}
