import SwiftUI

@main
struct RetailFlowApp: App {
  @StateObject private var healthCheck = HealthCheckViewModel()

  var body: some Scene {
    WindowGroup {
      Group {
        if healthCheck.isChecking {
          LoadingView(message: "Connecting to backend...")
        } else if healthCheck.isConnected {
          ContentView()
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
