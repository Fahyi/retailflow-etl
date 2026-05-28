import Foundation

/// Codable models matching the FastAPI response schemas.
/// All data displayed in the SwiftUI app is fetched from the backend API;
/// SwiftUI never accesses SQLite or performs ETL logic directly.


struct HealthResponse: Codable {
    let status: String
    let message: String
}


struct ETLRunRequest: Codable {
    let orders_path: String
    let products_path: String
    let customers_path: String
}

struct ETLRunResponse: Codable {
    let status: String
    let message: String
}

struct ETLLogResponse: Codable, Identifiable {
    let id: Int
    let run_timestamp: String
    let orders_extracted: Int
    let products_extracted: Int
    let customers_extracted: Int
    let duplicates_removed: Int
    let cancelled_filtered: Int
    let invalid_rows: Int
    let final_loaded: Int
    let status: String
    let error_message: String?
}


struct DashboardSummary: Codable {
    let total_revenue: Double
    let total_orders: Int
    let average_order_value: Double
}

struct SalesByMonth: Codable, Identifiable {
    var id: String { year_month }
    let year_month: String
    let total_revenue: Double
    let order_count: Int
}

struct SalesByProduct: Codable, Identifiable {
    var id: String { product_id }
    let product_id: String
    let product_name: String
    let total_revenue: Double
    let total_quantity: Int
}

struct SalesByCategory: Codable, Identifiable {
    var id: String { category }
    let category: String
    let total_revenue: Double
}

struct TopCustomer: Codable, Identifiable {
    var id: String { customer_id }
    let customer_id: String
    let customer_name: String
    let order_count: Int
    let total_spent: Double
}


/// Response for GET /dashboard/ai-insight.
/// provider_used: "ollama" | "openrouter" | "rule_based"
struct AIInsightResponse: Codable {
    let insight: String
    let provider_used: String
    let is_fallback: Bool
}


struct PreviewOrdersRequest: Codable {
    let orders_path: String
}

struct PreviewProductsRequest: Codable {
    let products_path: String
}

struct PreviewCustomersRequest: Codable {
    let customers_path: String
}

struct PreviewResponse: Codable {
    let rows: [[String: AnyCodableValue]]
    let total_rows: Int
    let preview_rows: Int
    let columns: [String]
    let missing_required_columns: [String]
    let invalid_rows_count: Int
}

/// A type-erased Codable wrapper for handling mixed JSON values
/// (String, Int, Double, Bool, null) in CSV row dictionaries.
enum AnyCodableValue: Codable, CustomStringConvertible {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let intVal = try? container.decode(Int.self) {
            self = .int(intVal)
        } else if let doubleVal = try? container.decode(Double.self) {
            self = .double(doubleVal)
        } else if let boolVal = try? container.decode(Bool.self) {
            self = .bool(boolVal)
        } else if let strVal = try? container.decode(String.self) {
            self = .string(strVal)
        } else {
            self = .null
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let v): try container.encode(v)
        case .int(let v): try container.encode(v)
        case .double(let v): try container.encode(v)
        case .bool(let v): try container.encode(v)
        case .null: try container.encodeNil()
        }
    }

    var description: String {
        switch self {
        case .string(let v): return v
        case .int(let v): return "\(v)"
        case .double(let v):
            // Format as clean number (remove trailing zeros)
            return v.truncatingRemainder(dividingBy: 1) == 0
                ? String(format: "%.0f", v)
                : String(format: "%.2f", v)
        case .bool(let v): return v ? "true" : "false"
        case .null: return "—"
        }
    }
}



struct AITestConnectionResponse: Codable {
    let status: String
    let message: String
}


struct AIChatMessage: Codable {
    let role: String
    let content: String
}

struct AIChatRequest: Codable {
    let message: String
    let history: [AIChatMessage]
}

struct AIChatResponse: Codable {
    let reply: String
    let blocked_by_guardrail: Bool
}


struct APIErrorResponse: Codable {
    let detail: String
}

/// Represents possible API errors in the app.
enum APIError: LocalizedError {
    case networkError(String)
    case serverError(Int, String)
    case decodingError(String)

    var errorDescription: String? {
        switch self {
        case .networkError(let message):
            return "Network error: \(message)"
        case .serverError(let code, let detail):
            return "Server error (\(code)): \(detail)"
        case .decodingError(let message):
            return "Data error: \(message)"
        }
    }
}
