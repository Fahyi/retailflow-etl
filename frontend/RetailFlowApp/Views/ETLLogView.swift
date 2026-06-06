import SwiftUI

/// ETL Log screen — displays the most recent ETL pipeline run details.
///
/// Fetches the latest log entry from GET /etl/log and shows extraction
/// counts, transformation stats, and the final load result in a structured layout.
struct ETLLogView: View {
  @EnvironmentObject private var session: AppSession
  @StateObject private var viewModel = ETLLogViewModel()

  var body: some View {
    VStack(spacing: 0) {
      // Header
      HStack {
        Text("ETL Pipeline Log")
          .font(.title2)
          .fontWeight(.bold)

        Spacer()

        Button {
          viewModel.fetchLog(session: session)
        } label: {
          Label("Refresh", systemImage: "arrow.clockwise")
        }
        .buttonStyle(.bordered)
        .keyboardShortcut("r", modifiers: .command)
        .disabled(viewModel.isLoading)
      }
      .padding(16)

      Divider()

      // Content
      if viewModel.isLoading {
        Spacer()
        ProgressView("Loading ETL log...")
        Spacer()
      } else if let error = viewModel.errorMessage {
        Spacer()
        errorView(message: error)
        Spacer()
      } else if let log = viewModel.logEntry {
        logDetailView(log: log)
      } else {
        Spacer()
        emptyStateView
        Spacer()
      }
    }
    .onAppear {
      viewModel.fetchLog(session: session)
    }
    .onChange(of: session.lastETLCompletedAt) { _ in
      viewModel.fetchLog(session: session)
    }
  }

  private func logDetailView(log: ETLLogResponse) -> some View {
    ScrollView {
      VStack(spacing: 20) {
        // Status Banner
        statusBanner(log: log)

        // Extraction Section
        sectionCard(title: "Extraction", icon: "square.and.arrow.down") {
          statRow(label: "Orders extracted", value: "\(log.orders_extracted) rows")
          statRow(label: "Products extracted", value: "\(log.products_extracted) rows")
          statRow(label: "Customers extracted", value: "\(log.customers_extracted) rows")
        }

        // Transformation Section
        sectionCard(title: "Transformation", icon: "wand.and.stars") {
          statRow(label: "Duplicates removed", value: "\(log.duplicates_removed)")
          statRow(label: "Cancelled orders filtered", value: "\(log.cancelled_filtered)")
          statRow(label: "Invalid rows excluded", value: "\(log.invalid_rows)")
        }

        // Load Section
        sectionCard(title: "Load", icon: "externaldrive.fill") {
          statRow(label: "Final rows loaded", value: "\(log.final_loaded)")
          statRow(
            label: "Status", value: log.status.capitalized,
            valueColor: log.status == "success" ? .green : .red)
        }

        // Error message if failed
        if let errorMsg = log.error_message, !errorMsg.isEmpty {
          sectionCard(title: "Error Details", icon: "exclamationmark.triangle.fill") {
            Text(errorMsg)
              .font(.system(.body, design: .monospaced))
              .foregroundColor(.red)
              .frame(maxWidth: .infinity, alignment: .leading)
          }
        }
      }
      .padding(24)
    }
  }

  private func statusBanner(log: ETLLogResponse) -> some View {
    HStack(spacing: 12) {
      Image(systemName: log.status == "success" ? "checkmark.circle.fill" : "xmark.circle.fill")
        .font(.title)
        .foregroundColor(log.status == "success" ? .green : .red)

      VStack(alignment: .leading, spacing: 2) {
        Text(log.status == "success" ? "ETL Completed Successfully" : "ETL Failed")
          .font(.headline)
        Text(viewModel.formattedTimestamp(log.run_timestamp))
          .font(.subheadline)
          .foregroundColor(.secondary)
      }

      Spacer()
    }
    .padding(16)
    .background(
      RoundedRectangle(cornerRadius: 10)
        .fill(log.status == "success" ? Color.green.opacity(0.08) : Color.red.opacity(0.08))
    )
  }

  private func sectionCard<Content: View>(
    title: String,
    icon: String,
    @ViewBuilder content: () -> Content
  ) -> some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(spacing: 8) {
        Image(systemName: icon)
          .foregroundColor(.accentColor)
        Text(title)
          .font(.headline)
      }

      VStack(spacing: 8) {
        content()
      }
    }
    .padding(16)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      RoundedRectangle(cornerRadius: 10)
        .fill(Color.platformControlBackground)
    )
  }

  private func statRow(label: String, value: String, valueColor: Color = .primary) -> some View {
    HStack {
      Text(label)
        .foregroundColor(.secondary)
      Spacer()
      Text(value)
        .fontWeight(.medium)
        .foregroundColor(valueColor)
    }
  }

  private var emptyStateView: some View {
    VStack(spacing: 12) {
      Image(systemName: "doc.text.magnifyingglass")
        .font(.system(size: 48))
        .foregroundColor(.secondary.opacity(0.5))
      Text("No ETL Log Available")
        .font(.title3)
        .fontWeight(.medium)
      Text("Import data and run the ETL pipeline to see results here.")
        .font(.subheadline)
        .foregroundColor(.secondary)
    }
  }

  private func errorView(message: String) -> some View {
    VStack(spacing: 12) {
      Image(systemName: "exclamationmark.triangle")
        .font(.system(size: 48))
        .foregroundColor(.orange)
      Text("Failed to Load Log")
        .font(.title3)
        .fontWeight(.medium)
      Text(message)
        .font(.subheadline)
        .foregroundColor(.secondary)
        .multilineTextAlignment(.center)

      Button("Retry") {
        viewModel.fetchLog(session: session)
      }
      .buttonStyle(.bordered)
    }
    .padding()
  }
}
