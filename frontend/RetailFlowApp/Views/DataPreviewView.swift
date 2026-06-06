import SwiftUI
import UniformTypeIdentifiers
import os

/// Data Preview screen — displays raw CSV data with validation metadata.
///
/// Users can switch between Orders, Products, and Customers tabs.
/// Each tab shows the first 50 rows of the selected CSV file in a scrollable
/// table, along with a validation summary (total rows, missing columns,
/// invalid rows count).
struct DataPreviewView: View {
    @EnvironmentObject private var session: AppSession
    @StateObject private var viewModel = DataPreviewViewModel()
    @State private var showingFileImporter = false

    var body: some View {
        VStack(spacing: 0) {
            // Header with tab picker
            headerSection

            Divider()

            // Content
            if viewModel.isLoading {
                Spacer()
                ProgressView("Loading preview...")
                Spacer()
            } else if !viewModel.hasCurrentPath(session: session) {
                Spacer()
                noFileSelectedView
                Spacer()
            } else if let error = viewModel.errorMessage {
                Spacer()
                errorView(message: error)
                Spacer()
            } else if let preview = viewModel.currentPreview {
                previewContent(preview: preview)
            } else {
                Spacer()
                loadPromptView
                Spacer()
            }
        }
        .fileImporter(
            isPresented: $showingFileImporter,
            allowedContentTypes: [
                UTType.commaSeparatedText,
                UTType(filenameExtension: "csv") ?? .commaSeparatedText
            ],
            allowsMultipleSelection: false
        ) { result in
            do {
                guard let url = try result.get().first else { return }
                try viewModel.importCSV(url, session: session)
                viewModel.fetchCurrentPreview(session: session)
            } catch {
                Logger().error("Failed to select file: \(error.localizedDescription)")
                viewModel.errorMessage = "Failed to import CSV: \(error.localizedDescription)"
            }
        }
        .onChange(of: viewModel.selectedTab) { _ in
            if viewModel.currentPreview == nil && viewModel.hasCurrentPath(session: session) {
                viewModel.fetchCurrentPreview(session: session)
            }
        }
        .onChange(of: session.ordersPath) { _ in
            viewModel.clearPreview(for: .orders)
        }
        .onChange(of: session.productsPath) { _ in
            viewModel.clearPreview(for: .products)
        }
        .onChange(of: session.customersPath) { _ in
            viewModel.clearPreview(for: .customers)
        }
    }


    private var headerSection: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Data Preview")
                    .font(.title2)
                    .fontWeight(.bold)

                Spacer()

                // File selector for current tab
                Button {
                    showingFileImporter = true
                } label: {
                    Label("Select CSV", systemImage: "doc.badge.plus")
                }
                .buttonStyle(.bordered)

                if viewModel.hasCurrentPath(session: session) {
                    Button {
                        viewModel.fetchCurrentPreview(session: session)
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)
                    .keyboardShortcut("r", modifiers: .command)
                    .disabled(viewModel.isLoading)
                }
            }

            // Tab picker
            Picker("CSV Type", selection: $viewModel.selectedTab) {
                ForEach(PreviewTab.allCases) { tab in
                    Label(tab.rawValue, systemImage: tab.icon)
                        .tag(tab)
                }
            }
            .pickerStyle(.segmented)

            if let filename = viewModel.filename(for: viewModel.selectedTab, session: session) {
                Label(filename, systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .help(viewModel.path(for: viewModel.selectedTab, session: session) ?? filename)
            }
        }
        .padding(16)
    }


    private func previewContent(preview: PreviewResponse) -> some View {
        VStack(spacing: 0) {
            // Validation summary
            validationSummary(preview: preview)

            Divider()

            if !preview.invalid_preview_rows.isEmpty {
                invalidRowsCallout(preview: preview)

                Divider()
            }

            // Data table
            if preview.rows.isEmpty {
                Spacer()
                Text("No rows to display.")
                    .foregroundColor(.secondary)
                Spacer()
            } else {
                dataTable(preview: preview)
            }
        }
    }


    private func validationSummary(preview: PreviewResponse) -> some View {
        HStack(spacing: 24) {
            summaryItem(
                icon: "doc.text",
                label: "Total Rows",
                value: "\(preview.total_rows)",
                color: .blue
            )

            summaryItem(
                icon: "eye",
                label: "Showing",
                value: "\(preview.preview_rows) rows",
                color: .green
            )

            summaryItem(
                icon: "exclamationmark.triangle",
                label: "Invalid Rows",
                value: "\(preview.invalid_rows_count)",
                color: preview.invalid_rows_count > 0 ? .orange : .green
            )

            if !preview.missing_required_columns.isEmpty {
                summaryItem(
                    icon: "xmark.circle",
                    label: "Missing Columns",
                    value: preview.missing_required_columns.joined(separator: ", "),
                    color: .red
                )
            } else {
                summaryItem(
                    icon: "checkmark.circle",
                    label: "Columns",
                    value: "All present",
                    color: .green
                )
            }

            Spacer()
        }
        .padding(12)
        .background(Color.platformControlBackground)
    }

    private func invalidRowsCallout(preview: PreviewResponse) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
                .font(.caption)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 3) {
                Text("\(preview.invalid_preview_rows.count) flagged row\(preview.invalid_preview_rows.count == 1 ? "" : "s") visible in this preview")
                    .font(.caption)
                    .fontWeight(.semibold)

                Text("Highlighted cells show the exact fields that need attention before ETL cleaning.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.08))
    }

    private func summaryItem(icon: String, label: String, value: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.caption)
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.caption)
                    .fontWeight(.medium)
                    .lineLimit(1)
            }
        }
    }


    private func dataTable(preview: PreviewResponse) -> some View {
        ScrollView([.horizontal, .vertical]) {
            LazyVStack(alignment: .leading, spacing: 0) {
                // Header row
                HStack(spacing: 0) {
                    // Row number column
                    Text("#")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .frame(width: 40, alignment: .center)
                        .padding(.vertical, 6)
                        .background(Color.accentColor.opacity(0.1))

                    ForEach(preview.columns, id: \.self) { column in
                        Text(column)
                            .font(.caption2)
                            .fontWeight(.bold)
                            .frame(width: columnWidth(for: column), alignment: .leading)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Color.accentColor.opacity(0.1))
                    }
                }

                Divider()

                // Data rows
                ForEach(Array(preview.rows.enumerated()), id: \.offset) { index, row in
                    let issue = viewModel.validationIssue(for: index, in: preview)

                    HStack(spacing: 0) {
                        // Row number
                        HStack(spacing: 3) {
                            if issue != nil {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.system(size: 8))
                                    .foregroundColor(.orange)
                            }

                            Text("\(index + 1)")
                                .font(.system(.caption2, design: .monospaced))
                                .foregroundColor(issue == nil ? .secondary : .orange)
                        }
                        .frame(width: 40, alignment: .center)
                        .padding(.vertical, 4)
                        .help(issue.map { viewModel.validationSummary(for: $0) } ?? "Row \(index + 1)")

                        ForEach(preview.columns, id: \.self) { column in
                            let value = row[column]?.description ?? "—"
                            let isInvalidCell = viewModel.isInvalidCell(
                                rowIndex: index,
                                column: column,
                                preview: preview
                            )

                            Text(value)
                                .font(.system(.caption2, design: .monospaced))
                                .frame(width: columnWidth(for: column), alignment: .leading)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .lineLimit(1)
                                .background(cellBackground(isInvalid: isInvalidCell))
                                .help(isInvalidCell ? (issue.map { viewModel.validationSummary(for: $0) } ?? value) : value)
                        }
                    }
                    .background(rowBackground(index: index, hasIssue: issue != nil))
                }
            }
        }
    }

    private func rowBackground(index: Int, hasIssue: Bool) -> Color {
        if hasIssue {
            return Color.orange.opacity(0.07)
        }
        return index % 2 == 0 ? Color.clear : Color.platformControlBackground.opacity(0.5)
    }

    private func cellBackground(isInvalid: Bool) -> Color {
        isInvalid ? Color.orange.opacity(0.18) : Color.clear
    }

    /// Determine column width based on column name.
    private func columnWidth(for column: String) -> CGFloat {
        switch column {
        case "email":
            return 200
        case "customer_name", "product_name":
            return 160
        case "order_date":
            return 110
        case "order_id", "customer_id", "product_id":
            return 100
        case "category", "status":
            return 100
        case "quantity", "price":
            return 80
        default:
            return 120
        }
    }


    private var noFileSelectedView: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 48))
                .foregroundColor(.secondary.opacity(0.4))

            Text("No File Selected")
                .font(.title3)
                .fontWeight(.medium)

            Text("Select a CSV file to preview its contents.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button {
                showingFileImporter = true
            } label: {
                Label("Select \(viewModel.selectedTab.rawValue) CSV", systemImage: "doc.badge.plus")
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut("r", modifiers: .command)
        }
    }

    private var loadPromptView: some View {
        VStack(spacing: 12) {
            Image(systemName: "arrow.down.doc")
                .font(.system(size: 48))
                .foregroundColor(.secondary.opacity(0.4))

            Text("Ready to Preview")
                .font(.title3)
                .fontWeight(.medium)

            Text("Click Refresh to load preview data for this file.")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Button {
                viewModel.fetchCurrentPreview(session: session)
            } label: {
                Label("Load Preview", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func errorView(message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.orange)
            Text("Preview Failed")
                .font(.title3)
                .fontWeight(.medium)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button("Retry") {
                viewModel.fetchCurrentPreview(session: session)
            }
            .buttonStyle(.bordered)
        }
        .padding()
    }

    // File picker is now handled by the .fileImporter modifier on the main VStack
}
