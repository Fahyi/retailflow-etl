import Foundation

/// ViewModel for the ETL Log screen.
///
/// Fetches the most recent ETL log entry from GET /etl/log and exposes
/// it to the view. Handles loading and error states.
@MainActor
class ETLLogViewModel: ObservableObject {

    @Published var logEntry: ETLLogResponse?
    @Published var isLoading = false
    @Published var errorMessage: String?

    /// Whether there is a log entry to display.
    var hasLog: Bool { logEntry != nil }

    /// Fetch the latest ETL log from the backend.
    func fetchLog(session: AppSession? = nil) {
        isLoading = true
        errorMessage = nil

        Task {
            do {
                let log = try await APIService.shared.getETLLog()
                self.logEntry = log
                session?.latestLog = log
            } catch let apiError as APIError {
                // 404 means no log yet — not a real error, just empty state
                if case .serverError(404, _) = apiError {
                    self.logEntry = nil
                    session?.latestLog = nil
                    self.errorMessage = nil
                } else {
                    self.errorMessage = apiError.localizedDescription
                }
            } catch {
                self.errorMessage = error.localizedDescription
            }
            self.isLoading = false
        }
    }

    /// Format the timestamp for display.
    func formattedTimestamp(_ raw: String) -> String {
        // The backend returns ISO 8601 format; show a human-readable version
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        if let date = isoFormatter.date(from: raw) {
            let displayFormatter = DateFormatter()
            displayFormatter.dateStyle = .medium
            displayFormatter.timeStyle = .medium
            return displayFormatter.string(from: date)
        }

        // Fallback: try without fractional seconds
        isoFormatter.formatOptions = [.withInternetDateTime]
        if let date = isoFormatter.date(from: raw) {
            let displayFormatter = DateFormatter()
            displayFormatter.dateStyle = .medium
            displayFormatter.timeStyle = .medium
            return displayFormatter.string(from: date)
        }

        return raw
    }
}
