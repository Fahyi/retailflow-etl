import SwiftUI
import UniformTypeIdentifiers
import os

struct ImportDataView: View {
  @EnvironmentObject private var session: AppSession
  @StateObject private var viewModel = ImportViewModel()
  @State private var showingFileImporter = false
  @State private var selectedFileType: CSVFileType?

  var body: some View {
    VStack(spacing: 0) {
      // Header
      headerSection

      Divider()

      // File selection cards
      ScrollView {
        VStack(spacing: 16) {
          sampleDatasetPanel

	          fileCard(
	            title: "Orders CSV",
	            icon: "cart.fill",
	            filename: session.filename(for: .orders),
	            storedPath: session.ordersPath,
	            isSelected: session.ordersPath != nil,
	            fileType: .orders
	          )

	          fileCard(
	            title: "Products CSV",
	            icon: "shippingbox.fill",
	            filename: session.filename(for: .products),
	            storedPath: session.productsPath,
	            isSelected: session.productsPath != nil,
	            fileType: .products
	          )

	          fileCard(
	            title: "Customers CSV",
	            icon: "person.2.fill",
	            filename: session.filename(for: .customers),
	            storedPath: session.customersPath,
	            isSelected: session.customersPath != nil,
	            fileType: .customers
	          )
        }
        .padding(24)
      }

      Divider()

      // Bottom action bar
      actionBar
    }
    .alert("ETL Completed", isPresented: $viewModel.showSuccess) {
      Button("OK") {}
    } message: {
      Text(viewModel.successMessage)
    }
    .alert("ETL Error", isPresented: $viewModel.showError) {
      Button("OK") {}
    } message: {
      Text(viewModel.errorMessage)
    }
    .fileImporter(
      isPresented: $showingFileImporter,
      allowedContentTypes: [
        UTType.commaSeparatedText,
        UTType(filenameExtension: "csv") ?? .commaSeparatedText,
      ],
      allowsMultipleSelection: false
    ) { result in
      do {
        guard let url = try result.get().first, let type = selectedFileType else { return }
	        viewModel.setFile(url, for: type, session: session)
      } catch {
        Logger().error("Failed to select file: \(error.localizedDescription)")
      }
    }
  }

  private var headerSection: some View {
    HStack(spacing: 16) {
      VStack(alignment: .leading, spacing: 4) {
        Text("Import Data")
          .font(.title2)
          .fontWeight(.bold)

        if session.usingSampleData {
          Label("Portfolio sample data selected", systemImage: "sparkles")
            .font(.caption)
            .foregroundColor(.secondary)
        } else {
          Text("Select CSV files or load the sample dataset for a quick demo")
            .font(.subheadline)
            .foregroundColor(.secondary)
        }
      }

      Spacer()

      Button {
        viewModel.loadSampleData(session: session)
      } label: {
        HStack(spacing: 6) {
          if viewModel.isLoadingSample {
            ProgressView()
              .controlSize(.small)
          } else {
            Image(systemName: "sparkles")
          }
          Text("Use Sample Data")
        }
      }
      .buttonStyle(.bordered)
      .disabled(viewModel.isRunning || viewModel.isLoadingSample)
      .help("Select the bundled portfolio demo CSV files")
    }
    .padding(16)
    .frame(maxWidth: .infinity)
  }

  private func fileCard(
    title: String,
	    icon: String,
	    filename: String?,
	    storedPath: String?,
	    isSelected: Bool,
	    fileType: CSVFileType
  ) -> some View {
    HStack(spacing: 16) {
      // Icon
      Image(systemName: icon)
        .font(.title2)
        .foregroundColor(isSelected ? .green : .secondary)
        .frame(width: 40)

      // File info
      VStack(alignment: .leading, spacing: 4) {
        Text(title)
          .font(.headline)
        if let name = filename {
          HStack(spacing: 4) {
            Image(systemName: "checkmark.circle.fill")
              .foregroundColor(.green)
              .font(.caption)
	            Text(name)
	              .font(.subheadline)
	              .foregroundColor(.secondary)
	          }
	          .help(storedPath ?? name)
        } else {
          Text("No file selected")
            .font(.subheadline)
            .foregroundColor(.secondary.opacity(0.6))
        }
      }

      Spacer()

      // Select button
      Button(isSelected ? "Change" : "Select File") {
        selectedFileType = fileType
        showingFileImporter = true
      }
	      .buttonStyle(.bordered)

	      if isSelected {
	        Button {
	          session.clearFile(fileType)
	        } label: {
	          Image(systemName: "xmark.circle.fill")
	            .foregroundColor(.secondary)
	        }
	        .buttonStyle(.plain)
	        .help("Remove \(title)")
	      }
	    }
    .padding(16)
    .background(
      RoundedRectangle(cornerRadius: 10)
        .fill(isSelected ? Color.green.opacity(0.05) : Color.platformControlBackground)
    )
    .overlay(
      RoundedRectangle(cornerRadius: 10)
        .stroke(isSelected ? Color.green.opacity(0.3) : Color.clear, lineWidth: 1)
    )
  }

  private var sampleDatasetPanel: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(alignment: .top, spacing: 10) {
        Image(systemName: session.usingSampleData ? "checkmark.shield.fill" : "sparkles")
          .font(.title3)
          .foregroundColor(session.usingSampleData ? .green : .blue)
          .frame(width: 24)

        VStack(alignment: .leading, spacing: 4) {
          Text("Portfolio Demo Dataset")
            .font(.headline)

          Text("539 raw orders with duplicates, cancelled orders, invalid dates, and lookup joins.")
            .font(.subheadline)
            .foregroundColor(.secondary)
        }

        Spacer()

        if session.usingSampleData {
          Label("Selected", systemImage: "checkmark.circle.fill")
            .font(.caption)
            .foregroundColor(.green)
        }
      }

      HStack(spacing: 10) {
        demoStat("Raw orders", "539")
        demoStat("Clean orders", "460")
        demoStat("Excluded", "79")
        demoStat("Revenue", "$61,409.59")
      }
    }
    .padding(16)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      RoundedRectangle(cornerRadius: 10)
        .fill(Color.platformControlBackground)
    )
    .overlay(
      RoundedRectangle(cornerRadius: 10)
        .stroke((session.usingSampleData ? Color.green : Color.blue).opacity(0.2), lineWidth: 1)
    )
  }

  private func demoStat(_ label: String, _ value: String) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(value)
        .font(.headline)
        .fontWeight(.semibold)
        .lineLimit(1)
        .minimumScaleFactor(0.8)

      Text(label)
        .font(.caption)
        .foregroundColor(.secondary)
        .lineLimit(1)
    }
    .padding(.horizontal, 10)
    .padding(.vertical, 8)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      RoundedRectangle(cornerRadius: 8)
        .fill(Color.platformWindowBackground.opacity(0.6))
    )
  }

  private var actionBar: some View {
    HStack {
	      Button("Clear All") {
	        viewModel.clearAll(session: session)
	      }
	      .buttonStyle(.bordered)
	      .disabled(viewModel.isRunning || viewModel.isLoadingSample || !session.hasAnyFileSelected)

	      if let lastRun = session.formattedLastRun() {
	        Label("Last ETL: \(lastRun)", systemImage: "checkmark.circle")
	          .font(.caption)
	          .foregroundColor(.secondary)
	      }

      Spacer()

      if viewModel.isRunning {
        ProgressView()
          .scaleEffect(0.8)
          .padding(.trailing, 8)
        Text("Processing your data...")
          .foregroundColor(.secondary)
          .font(.subheadline)
      }

	      Button {
	        viewModel.runETL(session: session)
	      } label: {
        Label("Run ETL", systemImage: "play.fill")
          .padding(.horizontal, 8)
	      }
	      .buttonStyle(.borderedProminent)
	      .disabled(!session.allFilesSelected || viewModel.isRunning || viewModel.isLoadingSample)
    }
    .padding(16)
  }
}
