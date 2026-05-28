import Foundation

/// ViewModel for the Import Data screen.
///
/// Manages file selection state for the three CSV files, triggers the
/// ETL pipeline via the API, and tracks loading/success/error states.
@MainActor
class ImportViewModel: ObservableObject {


    /// Selected file path for each CSV type. Nil means not yet selected.
    @Published var ordersPath: String?
    @Published var productsPath: String?
    @Published var customersPath: String?

    /// Display name of each selected file (just the filename, not full path).
    var ordersFilename: String? { ordersPath.map { URL(fileURLWithPath: $0).lastPathComponent } }
    var productsFilename: String? { productsPath.map { URL(fileURLWithPath: $0).lastPathComponent } }
    var customersFilename: String? { customersPath.map { URL(fileURLWithPath: $0).lastPathComponent } }

    /// Whether all three files have been selected.
    var allFilesSelected: Bool {
        ordersPath != nil && productsPath != nil && customersPath != nil
    }


    @Published var isRunning = false
    @Published var showSuccess = false
    @Published var successMessage = ""
    @Published var showError = false
    @Published var errorMessage = ""


    /// Set the file path for a given CSV type.
    func setFile(_ url: URL, for type: CSVFileType) {
        // Start accessing the security-scoped resource for sandboxed apps
        let didAccess = url.startAccessingSecurityScopedResource()

        let path = url.path

        switch type {
        case .orders:
            ordersPath = path
        case .products:
            productsPath = path
        case .customers:
            customersPath = path
        }

        if didAccess {
            url.stopAccessingSecurityScopedResource()
        }
    }

    /// Clear all selected files and reset state.
    func clearAll() {
        ordersPath = nil
        productsPath = nil
        customersPath = nil
        showSuccess = false
        showError = false
    }

    /// Trigger the ETL pipeline by calling POST /etl/run.
    func runETL() {
        guard let orders = ordersPath,
              let products = productsPath,
              let customers = customersPath else { return }

        isRunning = true
        showSuccess = false
        showError = false

        Task {
            do {
                let response = try await APIService.shared.runETL(
                    ordersPath: orders,
                    productsPath: products,
                    customersPath: customers
                )
                self.successMessage = response.message
                self.showSuccess = true
            } catch {
                self.errorMessage = error.localizedDescription
                self.showError = true
            }
            self.isRunning = false
        }
    }
}


/// Identifies which CSV file slot is being set.
enum CSVFileType: String, CaseIterable {
    case orders = "Orders"
    case products = "Products"
    case customers = "Customers"
}
