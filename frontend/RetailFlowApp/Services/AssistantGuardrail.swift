import Foundation

/// Checks user prompts against unsupported terms and general out-of-scope topics.
class AssistantGuardrail {

  /// Terms we explicitly do not support yet due to lack of data
  private static let financialTerms = [
    "profit margin", "net profit", "gross profit", "cogs", "cost",
    "expenses", "ad spend", "shipping cost", "tax", "marketplace fees",
    "supplier", "inventory", "stock",
  ]

  /// General out-of-scope topics
  private static let outOfScopeTerms = [
    "weather", "politics", "joke", "knowledge", "code", "programming", "help me code",
  ]

  /// Returns a refusal string if blocked, else nil
  static func checkPrompt(_ prompt: String) -> String? {
    let lower = prompt.lowercased()

    for term in financialTerms {
      if lower.contains(term) {
        return
          "I'm sorry, but I don't have access to your costs, expenses, or inventory data yet. I can only answer questions based on your revenue, orders, and products."
      }
    }

    for term in outOfScopeTerms {
      if lower.contains(term) {
        return
          "I'm a retail assistant focused on your store's sales data. I can't help with general questions outside of RetailFlow."
      }
    }

    return nil
  }
}
