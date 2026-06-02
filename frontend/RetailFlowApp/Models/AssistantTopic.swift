import Foundation

/// Defines the predefined guided question topics available in the
/// RetailFlow Assistant. Each topic maps to a specific prompt template,
/// icon, and user-facing description.
enum AssistantTopic: String, CaseIterable, Identifiable {
    case salesSummary
    case topProducts
    case monthlyTrend
    case topCustomers
    case categoryPerformance
    case dataQuality
    case whatToFocus

    var id: String { rawValue }

    var title: String {
        switch self {
        case .salesSummary:         return "Sales Summary"
        case .topProducts:          return "Top Products"
        case .monthlyTrend:         return "Monthly Trend"
        case .topCustomers:         return "Top Customers"
        case .categoryPerformance:  return "Category Performance"
        case .dataQuality:          return "Data Quality"
        case .whatToFocus:          return "What to Focus On"
        }
    }

    var icon: String {
        switch self {
        case .salesSummary:         return "chart.bar.fill"
        case .topProducts:          return "star.fill"
        case .monthlyTrend:         return "chart.line.uptrend.xyaxis"
        case .topCustomers:         return "person.2.fill"
        case .categoryPerformance:  return "tag.fill"
        case .dataQuality:          return "checkmark.shield.fill"
        case .whatToFocus:          return "lightbulb.fill"
        }
    }

    var description: String {
        switch self {
        case .salesSummary:         return "Overview of revenue, orders, and AOV"
        case .topProducts:          return "Best-selling products by revenue"
        case .monthlyTrend:         return "Revenue changes over time"
        case .topCustomers:         return "Most active buyers"
        case .categoryPerformance:  return "Compare product categories"
        case .dataQuality:          return "ETL results and data health"
        case .whatToFocus:          return "Key insight and recommendation"
        }
    }

    /// The prompt template sent to Apple Foundation Models.
    /// The `BusinessContext.toFormattedString()` output is prepended
    /// to this prompt before sending.
    var promptTemplate: String {
        switch self {
        case .salesSummary:
            return """
            Based on the dashboard data provided, give a concise summary of the overall sales performance. \
            Include total revenue, total orders, average order value, and the revenue trend if monthly data is available. \
            Keep it to 2-3 short paragraphs. End with one actionable recommendation based only on the provided data.
            """

        case .topProducts:
            return """
            Analyze the top products by revenue from the dashboard data. Which products are performing best? \
            How do they compare in terms of revenue and quantity sold? Mention specific product names and numbers from the data. \
            Keep it to 2-3 short paragraphs. End with one recommendation about product focus.
            """

        case .monthlyTrend:
            return """
            Analyze the monthly revenue trend from the dashboard data. Is revenue increasing, decreasing, or stable? \
            Reference specific months and amounts from the data. If month-over-month change is available, mention it. \
            Keep it to 2-3 short paragraphs. End with one recommendation based on the trend.
            """

        case .topCustomers:
            return """
            Analyze the top customers by order count and spending from the dashboard data. \
            Who are the most valuable customers? Reference specific names and numbers from the data. \
            Keep it to 2-3 short paragraphs. End with one recommendation about customer engagement.
            """

        case .categoryPerformance:
            return """
            Compare the sales performance across product categories from the dashboard data. \
            Which categories lead and which underperform? Reference specific category names and revenue amounts. \
            Keep it to 2-3 short paragraphs. End with one recommendation about category strategy.
            """

        case .dataQuality:
            return """
            Summarize the ETL data quality results from the dashboard data. \
            How many rows were extracted versus loaded? What data was excluded (duplicates, cancelled, invalid) and how many? \
            Comment on the overall data health. Keep it to 2-3 short paragraphs. \
            If data quality information is not available, say so clearly.
            """

        case .whatToFocus:
            return """
            Based on all available dashboard data, identify the single most important business insight \
            and one concrete action the store owner should take. Reference specific numbers from the data. \
            Keep it brief — 2-3 short paragraphs maximum. Be practical and specific.
            """
        }
    }


    // MARK: - System Prompt

    /// The system prompt used for all Apple Foundation Models interactions.
    static let systemPrompt = """
    You are RetailFlow Assistant — a business insight tool for an e-commerce analytics dashboard.

    STRICT RULES:
    1. You may ONLY reference metrics explicitly provided in the DASHBOARD DATA section.
    2. If a metric is not provided or is listed under UNAVAILABLE DATA, say "This data is not available in the current dataset."
    3. Never invent, estimate, or extrapolate data that is not explicitly given.
    4. Keep your response to 2-3 concise paragraphs.
    5. Include exactly ONE actionable recommendation tied to the provided data.
    6. Do not discuss topics outside of the user's retail dashboard data.
    7. Do not mention any AI provider, model name, or technology.
    8. Do not claim to predict future performance.
    9. Format currency values with $ and two decimal places.
    10. If the question cannot be answered from the provided data, explain what data is available instead.
    """
}
