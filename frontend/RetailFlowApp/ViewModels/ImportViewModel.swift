import Foundation

/// ViewModel for the Import Data screen.
///
/// Manages file selection state for the three CSV files, triggers the
/// ETL pipeline via the API, and tracks loading/success/error states.
@MainActor
class ImportViewModel: ObservableObject {
    @Published var isRunning = false
    @Published var isLoadingSample = false
    @Published var showSuccess = false
    @Published var successMessage = ""
    @Published var showError = false
    @Published var errorMessage = ""


    /// Set the file path for a given CSV type.
    func setFile(_ url: URL, for type: CSVFileType, session: AppSession) {
        do {
            try session.importCSV(url, for: type)
        } catch {
            errorMessage = "Could not import \(type.rawValue) CSV: \(error.localizedDescription)"
            showError = true
        }
    }

    /// Clear all selected files and reset state.
    func clearAll(session: AppSession) {
        session.clearAllFiles()
        showSuccess = false
        showError = false
    }

    /// Load the canonical demo CSV file paths exposed by the backend.
    func loadSampleData(session: AppSession) {
        isLoadingSample = true
        showSuccess = false
        showError = false

        Task {
            do {
                let paths = try await APIService.shared.getSampleDataPaths()
                session.useSampleData(paths)
                self.successMessage = "Sample data selected. You can preview it or run ETL."
                self.showSuccess = true
            } catch {
                self.errorMessage = error.localizedDescription
                self.showError = true
            }
            self.isLoadingSample = false
        }
    }

    /// Trigger the ETL pipeline by calling POST /etl/run.
    func runETL(session: AppSession) {
        guard let orders = session.ordersPath,
              let products = session.productsPath,
              let customers = session.customersPath else { return }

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
                session.markETLSucceeded(response)
                session.latestLog = try? await APIService.shared.getETLLog()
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
