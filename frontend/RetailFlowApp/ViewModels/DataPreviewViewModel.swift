import Foundation

/// ViewModel for the Data Preview screen.
///
/// Manages file path state for each CSV type, fetches preview data from
/// the backend preview endpoints, and tracks loading/error states per tab.
@MainActor
class DataPreviewViewModel: ObservableObject {


    /// Currently selected CSV tab.
    @Published var selectedTab: PreviewTab = .orders

    /// File paths passed from the ImportViewModel or set manually.
    @Published var ordersPath: String?
    @Published var productsPath: String?
    @Published var customersPath: String?


    @Published var ordersPreview: PreviewResponse?
    @Published var productsPreview: PreviewResponse?
    @Published var customersPreview: PreviewResponse?


    @Published var isLoading = false
    @Published var errorMessage: String?

    /// The preview data for the currently selected tab.
    var currentPreview: PreviewResponse? {
        switch selectedTab {
        case .orders: return ordersPreview
        case .products: return productsPreview
        case .customers: return customersPreview
        }
    }

    /// The file path for the currently selected tab.
    var currentPath: String? {
        switch selectedTab {
        case .orders: return ordersPath
        case .products: return productsPath
        case .customers: return customersPath
        }
    }

    /// Whether the current tab has a file path set.
    var hasCurrentPath: Bool {
        currentPath != nil
    }


    /// Set file paths from the import screen (convenience).
    func setFilePaths(orders: String?, products: String?, customers: String?) {
        self.ordersPath = orders
        self.productsPath = products
        self.customersPath = customers
    }

    /// Fetch preview data for the currently selected tab.
    func fetchCurrentPreview() {
        guard let path = currentPath else { return }
        isLoading = true
        errorMessage = nil

        Task {
            do {
                let preview: PreviewResponse
                switch selectedTab {
                case .orders:
                    preview = try await APIService.shared.previewOrders(path: path)
                    self.ordersPreview = preview
                case .products:
                    preview = try await APIService.shared.previewProducts(path: path)
                    self.productsPreview = preview
                case .customers:
                    preview = try await APIService.shared.previewCustomers(path: path)
                    self.customersPreview = preview
                }
            } catch {
                self.errorMessage = error.localizedDescription
            }
            self.isLoading = false
        }
    }

    /// Fetch preview data for all tabs that have paths.
    func fetchAll() {
        isLoading = true
        errorMessage = nil

        Task {
            do {
                if let path = ordersPath {
                    self.ordersPreview = try await APIService.shared.previewOrders(path: path)
                }
                if let path = productsPath {
                    self.productsPreview = try await APIService.shared.previewProducts(path: path)
                }
                if let path = customersPath {
                    self.customersPreview = try await APIService.shared.previewCustomers(path: path)
                }
            } catch {
                self.errorMessage = error.localizedDescription
            }
            self.isLoading = false
        }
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
}
