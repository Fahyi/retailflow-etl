import SwiftUI

@main
struct RetailFlowApp: App {
  @StateObject private var healthCheck = HealthCheckViewModel()
  @StateObject private var appSession = AppSession()

  var body: some Scene {
    WindowGroup {
      Group {
        if healthCheck.isChecking {
          LoadingView(message: "Connecting to backend...")
        } else if healthCheck.isConnected {
          ContentView()
            .environmentObject(appSession)
        } else {
          BackendDisconnectedView(onRetry: {
            healthCheck.checkHealth()
          })
        }
      }
      .frame(minWidth: 900, minHeight: 650)
      .onAppear {
        healthCheck.checkHealth()
      }
    }
    #if os(macOS)
      .windowStyle(.titleBar)
    #endif
  }
}

/// Shared app state for the currently selected CSV files and latest ETL run.
///
/// Selected CSVs are copied into Application Support before their paths are
/// sent to the local backend. This keeps the backend from depending on
/// temporary security-scoped file picker URLs.
@MainActor
class AppSession: ObservableObject {
  @Published var ordersPath: String?
  @Published var productsPath: String?
  @Published var customersPath: String?

  @Published var ordersFilename: String?
  @Published var productsFilename: String?
  @Published var customersFilename: String?

  @Published var usingSampleData = false
  @Published var lastETLMessage: String?
  @Published var lastETLCompletedAt: Date?
  @Published var latestLog: ETLLogResponse?

  var allFilesSelected: Bool {
    ordersPath != nil && productsPath != nil && customersPath != nil
  }

  var hasAnyFileSelected: Bool {
    ordersPath != nil || productsPath != nil || customersPath != nil
  }

  func path(for type: CSVFileType) -> String? {
    switch type {
    case .orders: return ordersPath
    case .products: return productsPath
    case .customers: return customersPath
    }
  }

  func filename(for type: CSVFileType) -> String? {
    switch type {
    case .orders: return ordersFilename ?? ordersPath.map { URL(fileURLWithPath: $0).lastPathComponent }
    case .products: return productsFilename ?? productsPath.map { URL(fileURLWithPath: $0).lastPathComponent }
    case .customers: return customersFilename ?? customersPath.map { URL(fileURLWithPath: $0).lastPathComponent }
    }
  }

  func importCSV(_ url: URL, for type: CSVFileType) throws {
    let didAccess = url.startAccessingSecurityScopedResource()
    defer {
      if didAccess {
        url.stopAccessingSecurityScopedResource()
      }
    }

    let importsDirectory = try importDirectory()
    let fileExtension = url.pathExtension.isEmpty ? "csv" : url.pathExtension
    let destinationName = "\(type.rawValue.lowercased())-\(UUID().uuidString).\(fileExtension)"
    let destinationURL = importsDirectory.appendingPathComponent(destinationName)

    try FileManager.default.copyItem(at: url, to: destinationURL)
    setStoredFile(path: destinationURL.path, displayName: url.lastPathComponent, for: type)
    usingSampleData = false
  }

  func useSampleData(_ paths: SampleDataPathsResponse) {
    setStoredFile(path: paths.orders_path, displayName: "orders.csv", for: .orders)
    setStoredFile(path: paths.products_path, displayName: "products.csv", for: .products)
    setStoredFile(path: paths.customers_path, displayName: "customers.csv", for: .customers)
    usingSampleData = true
  }

  func clearFile(_ type: CSVFileType) {
    setStoredFile(path: nil, displayName: nil, for: type)
    usingSampleData = false
  }

  func clearAllFiles() {
    for type in CSVFileType.allCases {
      clearFile(type)
    }
    usingSampleData = false
    lastETLMessage = nil
    lastETLCompletedAt = nil
    latestLog = nil
  }

  func markETLSucceeded(_ response: ETLRunResponse) {
    lastETLMessage = response.message
    lastETLCompletedAt = Date()
  }

  func formattedLastRun() -> String? {
    guard let date = lastETLCompletedAt else { return nil }
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .short
    return formatter.string(from: date)
  }

  private func setStoredFile(path: String?, displayName: String?, for type: CSVFileType) {
    switch type {
    case .orders:
      ordersPath = path
      ordersFilename = displayName
    case .products:
      productsPath = path
      productsFilename = displayName
    case .customers:
      customersPath = path
      customersFilename = displayName
    }
  }

  private func importDirectory() throws -> URL {
    let baseURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    let directory = baseURL
      .appendingPathComponent("RetailFlow ETL", isDirectory: true)
      .appendingPathComponent("Imports", isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return directory
  }
}

/// Manages the backend connectivity state on app launch.
@MainActor
class HealthCheckViewModel: ObservableObject {
  @Published var isChecking = true
  @Published var isConnected = false

  func checkHealth() {
    isChecking = true
    isConnected = false

    Task {
      let connected = await APIService.shared.healthCheck()
      self.isConnected = connected
      self.isChecking = false
    }
  }
}

/// Main tabbed navigation after successful health check.
struct ContentView: View {
  var body: some View {
    TabView {
      ImportDataView()
        .tabItem {
          Label("Import Data", systemImage: "square.and.arrow.down")
        }

      ETLLogView()
        .tabItem {
          Label("ETL Log", systemImage: "doc.text.magnifyingglass")
        }

      DataPreviewView()
        .tabItem {
          Label("Data Preview", systemImage: "tablecells")
        }

      DashboardView()
        .tabItem {
          Label("Dashboard", systemImage: "chart.bar.fill")
        }

      AssistantView()
        .tabItem {
          Label("Assistant", systemImage: "sparkles")
        }
    }
    .frame(minWidth: 900, minHeight: 650)
  }
}

/// Displayed when the FastAPI backend is not reachable on launch.
struct BackendDisconnectedView: View {
  let onRetry: () -> Void

  var body: some View {
    VStack(spacing: 24) {
      Image(systemName: "wifi.slash")
        .font(.system(size: 64))
        .foregroundColor(.red.opacity(0.7))

      Text("Backend Not Connected")
        .font(.title)
        .fontWeight(.bold)

      Text("Please start the FastAPI server and retry.")
        .font(.body)
        .foregroundColor(.secondary)

      Text("Run in terminal:")
        .font(.caption)
        .foregroundColor(.secondary)

      Text("cd backend && python3 -m uvicorn main:app --host 127.0.0.1 --port 8000")
        .font(.system(.caption, design: .monospaced))
        .padding(12)
        .background(Color.platformWindowBackground.opacity(0.5))
        .cornerRadius(8)

      Button(action: onRetry) {
        Label("Retry Connection", systemImage: "arrow.clockwise")
          .padding(.horizontal, 16)
          .padding(.vertical, 8)
      }
      .buttonStyle(.borderedProminent)
    }
    .padding(48)
  }
}

/// A simple centered loading indicator with a message.
struct LoadingView: View {
  let message: String

  var body: some View {
    VStack(spacing: 16) {
      ProgressView()
        .scaleEffect(1.5)
      Text(message)
        .foregroundColor(.secondary)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}
