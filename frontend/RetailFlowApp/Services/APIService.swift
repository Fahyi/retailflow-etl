import Foundation

/// Centralized HTTP client for communicating with the FastAPI backend.
///
/// All API calls go through this service. Views and ViewModels never
/// construct URLRequests directly. The service handles JSON encoding,
/// decoding, and error mapping.
actor APIService {

    /// Shared singleton instance.
    static let shared = APIService()

    /// Base URL for the FastAPI backend running on localhost.
    private let baseURL = "http://127.0.0.1:8000"

    /// URLSession configured with a short timeout for localhost communication.
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)
    }


    /// Check if the backend is reachable.
    /// Returns `true` if GET /health returns status "ok", `false` otherwise.
    func healthCheck() async -> Bool {
        guard let url = URL(string: "\(baseURL)/health") else { return false }

        do {
            let (data, response) = try await session.data(from: url)
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                return false
            }
            let health = try JSONDecoder().decode(HealthResponse.self, from: data)
            return health.status == "ok"
        } catch {
            return false
        }
    }


    /// Trigger the ETL pipeline with the given CSV file paths.
    func runETL(ordersPath: String, productsPath: String, customersPath: String) async throws -> ETLRunResponse {
        let body = ETLRunRequest(
            orders_path: ordersPath,
            products_path: productsPath,
            customers_path: customersPath
        )
        return try await post(endpoint: "/etl/run", body: body)
    }

    /// Fetch the most recent ETL log entry.
    func getETLLog() async throws -> ETLLogResponse {
        return try await get(endpoint: "/etl/log")
    }

    /// Fetch canonical sample CSV paths from the local backend.
    func getSampleDataPaths() async throws -> SampleDataPathsResponse {
        return try await get(endpoint: "/sample-data/paths")
    }


    /// Fetch dashboard summary metrics.
    func getDashboardSummary() async throws -> DashboardSummary {
        return try await get(endpoint: "/dashboard/summary")
    }

    /// Fetch monthly sales data.
    func getSalesByMonth() async throws -> [SalesByMonth] {
        return try await get(endpoint: "/dashboard/sales-by-month")
    }

    /// Fetch product sales data.
    func getSalesByProduct() async throws -> [SalesByProduct] {
        return try await get(endpoint: "/dashboard/sales-by-product")
    }

    /// Fetch category sales data.
    func getSalesByCategory() async throws -> [SalesByCategory] {
        return try await get(endpoint: "/dashboard/sales-by-category")
    }

    /// Fetch top customers data.
    func getTopCustomers() async throws -> [TopCustomer] {
        return try await get(endpoint: "/dashboard/top-customers")
    }


    /// Fetch a preview of the raw orders CSV.
    func previewOrders(path: String) async throws -> PreviewResponse {
        let body = PreviewOrdersRequest(orders_path: path)
        return try await post(endpoint: "/preview/orders", body: body)
    }

    /// Fetch a preview of the raw products CSV.
    func previewProducts(path: String) async throws -> PreviewResponse {
        let body = PreviewProductsRequest(products_path: path)
        return try await post(endpoint: "/preview/products", body: body)
    }

    /// Fetch a preview of the raw customers CSV.
    func previewCustomers(path: String) async throws -> PreviewResponse {
        let body = PreviewCustomersRequest(customers_path: path)
        return try await post(endpoint: "/preview/customers", body: body)
    }


    /// Perform a GET request and decode the response.
    private func get<T: Decodable>(endpoint: String) async throws -> T {
        guard let url = URL(string: "\(baseURL)\(endpoint)") else {
            throw APIError.networkError("Invalid URL: \(endpoint)")
        }

        let (data, response) = try await performRequest(URLRequest(url: url))
        try validateResponse(response, data: data)
        return try decode(data)
    }

    /// Perform a POST request with a JSON body and decode the response.
    private func post<B: Encodable, T: Decodable>(endpoint: String, body: B) async throws -> T {
        guard let url = URL(string: "\(baseURL)\(endpoint)") else {
            throw APIError.networkError("Invalid URL: \(endpoint)")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await performRequest(request)
        try validateResponse(response, data: data)
        return try decode(data)
    }

    /// Execute a URLRequest, wrapping network errors.
    private func performRequest(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch {
            throw APIError.networkError(error.localizedDescription)
        }
    }

    /// Validate HTTP status code; throw APIError for non-2xx responses.
    private func validateResponse(_ response: URLResponse, data: Data) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.networkError("Invalid response from server")
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            // Try to extract the error detail from the response body
            let detail: String
            if let errorResponse = try? JSONDecoder().decode(APIErrorResponse.self, from: data) {
                detail = errorResponse.detail
            } else {
                detail = String(data: data, encoding: .utf8) ?? "Unknown error"
            }
            throw APIError.serverError(httpResponse.statusCode, detail)
        }
    }

    /// Decode JSON data, wrapping decoding errors.
    private func decode<T: Decodable>(_ data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error.localizedDescription)
        }
    }
}
