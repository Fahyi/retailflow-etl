import SwiftUI
import UniformTypeIdentifiers
import os

struct ImportDataView: View {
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
          fileCard(
            title: "Orders CSV",
            icon: "cart.fill",
            filename: viewModel.ordersFilename,
            isSelected: viewModel.ordersPath != nil,
            fileType: .orders
          )

          fileCard(
            title: "Products CSV",
            icon: "shippingbox.fill",
            filename: viewModel.productsFilename,
            isSelected: viewModel.productsPath != nil,
            fileType: .products
          )

          fileCard(
            title: "Customers CSV",
            icon: "person.2.fill",
            filename: viewModel.customersFilename,
            isSelected: viewModel.customersPath != nil,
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
        viewModel.setFile(url, for: type)
      } catch {
        Logger().error("Failed to select file: \(error.localizedDescription)")
      }
    }
  }

  private var headerSection: some View {
    VStack(spacing: 4) {
      Text("Import Data")
        .font(.title2)
        .fontWeight(.bold)
      Text("Select your CSV files to run the ETL pipeline")
        .font(.subheadline)
        .foregroundColor(.secondary)
    }
    .padding(.vertical, 16)
    .frame(maxWidth: .infinity)
  }

  private func fileCard(
    title: String,
    icon: String,
    filename: String?,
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

  private var actionBar: some View {
    HStack {
      Button("Clear All") {
        viewModel.clearAll()
      }
      .buttonStyle(.bordered)
      .disabled(viewModel.isRunning)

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
        viewModel.runETL()
      } label: {
        Label("Run ETL", systemImage: "play.fill")
          .padding(.horizontal, 8)
      }
      .buttonStyle(.borderedProminent)
      .disabled(!viewModel.allFilesSelected || viewModel.isRunning)
    }
    .padding(16)
  }
}
