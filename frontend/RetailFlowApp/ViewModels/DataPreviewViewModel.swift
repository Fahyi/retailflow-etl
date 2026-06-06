import Foundation

/// ViewModel for the Data Preview screen.
///
/// Manages file path state for each CSV type, fetches preview data from
/// the backend preview endpoints, and tracks loading/error states per tab.
@MainActor
class DataPreviewViewModel: ObservableObject {


    /// Currently selected CSV tab.
    @Published var selectedTab: PreviewTab = .orders

    @Published var ordersPreview: PreviewResponse?
    @Published var productsPreview: PreviewResponse?
    @Published var customersPreview: PreviewResponse?


    @Published var isLoading = false
    @Published var errorMessage: String?
    private var activeRequestID: UUID?

    /// The preview data for the currently selected tab.
    var currentPreview: PreviewResponse? {
        switch selectedTab {
        case .orders: return ordersPreview
        case .products: return productsPreview
        case .customers: return customersPreview
        }
    }

    /// Whether the current tab has a file path set.
    func hasCurrentPath(session: AppSession) -> Bool {
        path(for: selectedTab, session: session) != nil
    }


    func path(for tab: PreviewTab, session: AppSession) -> String? {
        switch tab {
        case .orders: return session.ordersPath
        case .products: return session.productsPath
        case .customers: return session.customersPath
        }
    }

    func filename(for tab: PreviewTab, session: AppSession) -> String? {
        session.filename(for: tab.fileType)
    }

    func importCSV(_ url: URL, session: AppSession) throws {
        try session.importCSV(url, for: selectedTab.fileType)
        clearPreview(for: selectedTab)
    }

    /// Fetch preview data for the currently selected tab.
    func fetchCurrentPreview(session: AppSession) {
        let tab = selectedTab
        guard let path = path(for: tab, session: session) else { return }
        let requestID = UUID()
        activeRequestID = requestID
        isLoading = true
        errorMessage = nil

        Task {
            do {
                let preview: PreviewResponse
                switch tab {
                case .orders:
                    preview = try await APIService.shared.previewOrders(path: path)
                    guard self.activeRequestID == requestID else { return }
                    self.ordersPreview = preview
                case .products:
                    preview = try await APIService.shared.previewProducts(path: path)
                    guard self.activeRequestID == requestID else { return }
                    self.productsPreview = preview
                case .customers:
                    preview = try await APIService.shared.previewCustomers(path: path)
                    guard self.activeRequestID == requestID else { return }
                    self.customersPreview = preview
                }
            } catch {
                guard self.activeRequestID == requestID else { return }
                self.errorMessage = error.localizedDescription
            }
            guard self.activeRequestID == requestID else { return }
            self.isLoading = false
        }
    }

    /// Fetch preview data for all tabs that have paths.
    func fetchAll(session: AppSession) {
        isLoading = true
        errorMessage = nil

        Task {
            do {
                if let path = session.ordersPath {
                    self.ordersPreview = try await APIService.shared.previewOrders(path: path)
                }
                if let path = session.productsPath {
                    self.productsPreview = try await APIService.shared.previewProducts(path: path)
                }
                if let path = session.customersPath {
                    self.customersPreview = try await APIService.shared.previewCustomers(path: path)
                }
            } catch {
                self.errorMessage = error.localizedDescription
            }
            self.isLoading = false
        }
    }

    func clearPreview(for tab: PreviewTab) {
        switch tab {
        case .orders: ordersPreview = nil
        case .products: productsPreview = nil
        case .customers: customersPreview = nil
        }
    }

    func validationIssue(for rowIndex: Int, in preview: PreviewResponse) -> PreviewValidationIssue? {
        preview.invalid_preview_rows.first { $0.row_index == rowIndex }
    }

    func isInvalidCell(rowIndex: Int, column: String, preview: PreviewResponse) -> Bool {
        validationIssue(for: rowIndex, in: preview)?.columns.contains(column) == true
    }

    func validationSummary(for issue: PreviewValidationIssue) -> String {
        issue.reasons.joined(separator: "\n")
    }
}


enum PreviewTab: String, CaseIterable, Identifiable {
    case orders = "Orders"
    case products = "Products"
    case customers = "Customers"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .orders: return "cart.fill"
        case .products: return "shippingbox.fill"
        case .customers: return "person.2.fill"
        }
    }

    var fileType: CSVFileType {
        switch self {
        case .orders: return .orders
        case .products: return .products
        case .customers: return .customers
        }
    }
}
