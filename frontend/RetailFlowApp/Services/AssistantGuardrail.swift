import Foundation

/// Pre-screens user interactions and topic selections against known
/// unsupported data areas. Returns a refusal message if the query
/// touches data that is not available in the dashboard dataset.
///
/// Guardrail checks run BEFORE any AI or rule-based generation.
struct AssistantGuardrail {

    /// Result of a guardrail check.
    enum CheckResult {
        /// The topic is allowed to proceed.
        case allowed
        /// The topic or query is blocked. Contains the user-facing explanation.
        case blocked(String)
    }


    // MARK: - Blocked Term Categories

    /// Financial/cost terms — no cost data in the dataset.
    private static let financialTerms = [
        "profit margin", "net profit", "gross profit", "cogs",
        "cost of goods", "cost", "expenses", "ad spend",
        "shipping cost", "tax", "marketplace fees", "markup",
        "break-even", "breakeven", "wholesale", "supplier cost",
    ]

    /// Inventory terms — no inventory data in the dataset.
    private static let inventoryTerms = [
        "inventory", "stock", "restock", "warehouse",
        "supply chain", "out of stock", "sku count", "supplier",
    ]

    /// Prediction/forecasting terms — no predictive model available.
    private static let predictionTerms = [
        "predict", "forecast", "will revenue", "next month",
        "next quarter", "next year", "projection", "estimated future",
    ]

    /// General out-of-scope terms.
    private static let outOfScopeTerms = [
        "weather", "politics", "joke", "recipe", "code",
        "programming", "homework", "news", "sports", "help me code",
        "write code", "knowledge", "who are you", "what are you",
    ]


    // MARK: - Check Methods

    /// Check a free-text prompt against all guardrail categories.
    /// Returns a blocked message if the prompt touches unsupported topics,
    /// or `nil` if the prompt is allowed.
    static func checkPrompt(_ prompt: String) -> String? {
        let result = checkPromptDetailed(prompt)
        switch result {
        case .allowed:
            return nil
        case .blocked(let message):
            return message
        }
    }

    /// Detailed guardrail check returning a structured result.
    static func checkPromptDetailed(_ prompt: String) -> CheckResult {
        let lower = prompt.lowercased()

        // Financial data check
        for term in financialTerms {
            if lower.contains(term) {
                return .blocked(
                    "I don't have access to cost, expense, or profit data. " +
                    "My analysis is based on revenue, orders, products, categories, and customers from your dashboard."
                )
            }
        }

        // Inventory check
        for term in inventoryTerms {
            if lower.contains(term) {
                return .blocked(
                    "Inventory data is not available in this dataset. " +
                    "I can tell you which products sell the most based on order history, " +
                    "but I cannot track stock levels or make restocking recommendations."
                )
            }
        }

        // Prediction check
        for term in predictionTerms {
            if lower.contains(term) {
                return .blocked(
                    "I can show you historical trends from your data, " +
                    "but I cannot predict or forecast future performance. " +
                    "Try asking about your monthly revenue trend instead."
                )
            }
        }

        // Out-of-scope check
        for term in outOfScopeTerms {
            if lower.contains(term) {
                return .blocked(
                    "I'm a retail analytics assistant focused on your store's sales data. " +
                    "I can help with revenue, products, categories, customers, and trends."
                )
            }
        }

        return .allowed
    }

    /// Check whether a guided topic can be answered with the current data.
    /// Some topics require specific data to be present.
    static func checkTopicAvailability(topic: AssistantTopic, context: BusinessContext) -> CheckResult {
        switch topic {
        case .dataQuality:
            if context.dataQuality == nil {
                return .blocked(
                    "No ETL log data is available yet. " +
                    "Please import your CSV files and run the ETL pipeline first to see data quality information."
                )
            }

        case .monthlyTrend:
            if context.monthlyRevenue.isEmpty {
                return .blocked(
                    "No monthly revenue data is available yet. " +
                    "Please run the ETL pipeline to generate monthly trend data."
                )
            }

        case .topCustomers:
            if context.topCustomers.isEmpty {
                return .blocked(
                    "No customer data is available yet. " +
                    "Please run the ETL pipeline to generate customer insights."
                )
            }

        case .topProducts:
            if context.topProducts.isEmpty {
                return .blocked(
                    "No product data is available yet. " +
                    "Please run the ETL pipeline to see product performance."
                )
            }

        case .categoryPerformance:
            if context.topCategories.isEmpty {
                return .blocked(
                    "No category data is available yet. " +
                    "Please run the ETL pipeline to see category performance."
                )
            }

        default:
            break
        }

        // General data check
        if !context.hasData {
            return .blocked(
                "No dashboard data is available yet. " +
                "Please import your CSV files and run the ETL pipeline first."
            )
        }

        return .allowed
    }
}
