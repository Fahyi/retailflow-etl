import SwiftUI
import Charts
import Foundation

/// Dashboard screen — displays metric cards and Swift Charts visualizations.
///
/// Fetches data from 5 FastAPI endpoints:
/// - GET /dashboard/summary → metric cards
/// - GET /dashboard/sales-by-month → line chart
/// - GET /dashboard/sales-by-category → bar chart
/// - GET /dashboard/sales-by-product → horizontal bar chart (top 5)
/// - GET /dashboard/top-customers → bar chart (top 5)
struct DashboardView: View {
    @EnvironmentObject private var session: AppSession
    @StateObject private var viewModel = DashboardViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerSection

            Divider()

            // Content
            if viewModel.isLoading {
                Spacer()
                ProgressView("Loading dashboard data...")
                Spacer()
            } else if let error = viewModel.errorMessage {
                Spacer()
                errorView(message: error)
                Spacer()
            } else if !viewModel.hasData {
                Spacer()
                emptyStateView
                Spacer()
            } else {
                dashboardContent
            }
        }
        .onAppear {
            viewModel.fetchAll()
        }
        .onChange(of: session.lastETLCompletedAt) { _ in
            viewModel.fetchAll()
        }
    }


    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Dashboard")
                    .font(.title2)
                    .fontWeight(.bold)

                if let lastRun = session.formattedLastRun() {
                    Text("Last ETL run: \(lastRun)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else if let latestLog = viewModel.latestLog {
                    Text("Latest ETL run: \(viewModel.formattedRunTimestamp(latestLog.run_timestamp))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else if viewModel.hasData {
                    Text("Loaded dashboard data from the local backend")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    Text("Run ETL to populate charts and metrics")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            Button {
                viewModel.fetchAll()
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
            .keyboardShortcut("r", modifiers: .command)
            .disabled(viewModel.isLoading)
        }
        .padding(16)
    }


    private var dashboardContent: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Metric Cards
                if let summary = viewModel.summary {
                    metricCardsSection(summary: summary)
                }

                if let log = viewModel.latestLog ?? session.latestLog {
                    pipelineQualitySection(log: log)
                }

                // Business Insight
                insightSection

                // Charts — 2x2 grid
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 16),
                    GridItem(.flexible(), spacing: 16),
                ], spacing: 16) {
                    monthlySalesChart
                    salesByCategoryChart
                    topProductsChart
                    topCustomersChart
                }
            }
            .padding(24)
        }
    }


    private func metricCardsSection(summary: DashboardSummary) -> some View {
        HStack(spacing: 16) {
            metricCard(
                title: "Total Revenue",
                value: viewModel.formatCurrency(summary.total_revenue),
                icon: "dollarsign.circle.fill",
                color: .green
            )

            metricCard(
                title: "Total Orders",
                value: viewModel.formatNumber(summary.total_orders),
                icon: "bag.fill",
                color: .blue
            )

            metricCard(
                title: "Average Order Value",
                value: viewModel.formatCurrency(summary.average_order_value),
                icon: "chart.line.uptrend.xyaxis",
                color: .orange
            )
        }
    }

    private func metricCard(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(color)
                Spacer()
            }

            Text(value)
                .font(.system(.title, design: .rounded))
                .fontWeight(.bold)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.platformControlBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(color.opacity(0.2), lineWidth: 1)
        )
    }


    private func pipelineQualitySection(log: ETLLogResponse) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.shield.fill")
                    .foregroundColor(.green)

                Text("Pipeline Quality")
                    .font(.headline)

                Text("\(retentionPercent(log: log)) of orders retained")
                    .font(.caption)
                    .fontWeight(.medium)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.green.opacity(0.12))
                    .foregroundColor(.green)
                    .clipShape(Capsule())

                Spacer()

                Text("Latest ETL run")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 12)], spacing: 12) {
                qualityStat(
                    title: "Extracted",
                    value: viewModel.formatNumber(log.orders_extracted),
                    icon: "tray.and.arrow.down.fill",
                    color: .blue
                )
                qualityStat(
                    title: "Loaded",
                    value: viewModel.formatNumber(log.final_loaded),
                    icon: "checkmark.circle.fill",
                    color: .green
                )
                qualityStat(
                    title: "Duplicates",
                    value: viewModel.formatNumber(log.duplicates_removed),
                    icon: "doc.on.doc.fill",
                    color: .indigo
                )
                qualityStat(
                    title: "Cancelled",
                    value: viewModel.formatNumber(log.cancelled_filtered),
                    icon: "minus.circle.fill",
                    color: .orange
                )
                qualityStat(
                    title: "Invalid",
                    value: viewModel.formatNumber(log.invalid_rows),
                    icon: "exclamationmark.triangle.fill",
                    color: log.invalid_rows > 0 ? .red : .green
                )
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.platformControlBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.green.opacity(0.18), lineWidth: 1)
        )
    }

    private func qualityStat(title: String, value: String, icon: String, color: Color) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(color)
                .frame(width: 16)

            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.platformWindowBackground.opacity(0.6))
        )
    }

    private func retentionPercent(log: ETLLogResponse) -> String {
        guard log.orders_extracted > 0 else { return "0%" }
        let retained = Double(log.final_loaded) / Double(log.orders_extracted) * 100
        return String(format: "%.1f%%", retained)
    }


    private var monthlySalesChart: some View {
        chartCard(title: "Monthly Sales Trend", isEmpty: viewModel.salesByMonth.isEmpty) {
            Chart(viewModel.salesByMonth) { item in
                LineMark(
                    x: .value("Month", item.year_month),
                    y: .value("Revenue", item.total_revenue)
                )
                .foregroundStyle(Color.blue.gradient)
                .interpolationMethod(.catmullRom)

                AreaMark(
                    x: .value("Month", item.year_month),
                    y: .value("Revenue", item.total_revenue)
                )
                .foregroundStyle(Color.blue.opacity(0.08).gradient)
                .interpolationMethod(.catmullRom)

                PointMark(
                    x: .value("Month", item.year_month),
                    y: .value("Revenue", item.total_revenue)
                )
                .foregroundStyle(Color.blue)
                .symbolSize(30)
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let v = value.as(Double.self) {
                            Text(viewModel.formatCompactCurrency(v))
                                .font(.caption2)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks { value in
                    AxisValueLabel {
                        if let month = value.as(String.self) {
                            // Show abbreviated month: "2024-10" → "Oct 24"
                            Text(abbreviateMonth(month))
                                .font(.caption2)
                        }
                    }
                }
            }
            .frame(height: 200)
        }
    }


    private var salesByCategoryChart: some View {
        chartCard(title: "Sales by Category", isEmpty: viewModel.salesByCategory.isEmpty) {
            Chart(viewModel.salesByCategory) { item in
                BarMark(
                    x: .value("Category", item.category),
                    y: .value("Revenue", item.total_revenue)
                )
                .foregroundStyle(by: .value("Category", item.category))
                .cornerRadius(4)
            }
            .chartLegend(.hidden)
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let v = value.as(Double.self) {
                            Text(viewModel.formatCompactCurrency(v))
                                .font(.caption2)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks { value in
                    AxisValueLabel {
                        if let cat = value.as(String.self) {
                            Text(cat)
                                .font(.caption2)
                        }
                    }
                }
            }
            .frame(height: 200)
        }
    }


    private var topProductsChart: some View {
        chartCard(title: "Top 5 Products by Revenue", isEmpty: viewModel.top5Products.isEmpty) {
            Chart(viewModel.top5Products) { item in
                BarMark(
                    x: .value("Revenue", item.total_revenue),
                    y: .value("Product", item.product_name)
                )
                .foregroundStyle(Color.indigo.gradient)
                .cornerRadius(4)
                .annotation(position: .trailing, alignment: .leading, spacing: 4) {
                    Text(viewModel.formatCompactCurrency(item.total_revenue))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .chartXAxis {
                AxisMarks { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let v = value.as(Double.self) {
                            Text(viewModel.formatCompactCurrency(v))
                                .font(.caption2)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisValueLabel {
                        if let name = value.as(String.self) {
                            Text(name)
                                .font(.caption2)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .frame(height: 200)
        }
    }


    private var topCustomersChart: some View {
        chartCard(title: "Top 5 Customers by Orders", isEmpty: viewModel.top5Customers.isEmpty) {
            Chart(viewModel.top5Customers) { item in
                BarMark(
                    x: .value("Orders", item.order_count),
                    y: .value("Customer", item.customer_name)
                )
                .foregroundStyle(Color.teal.gradient)
                .cornerRadius(4)
                .annotation(position: .trailing, alignment: .leading, spacing: 4) {
                    Text("\(item.order_count) orders")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .chartXAxis {
                AxisMarks { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let v = value.as(Int.self) {
                            Text("\(v)")
                                .font(.caption2)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisValueLabel {
                        if let name = value.as(String.self) {
                            Text(name)
                                .font(.caption2)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .frame(height: 200)
        }
    }


    /// A reusable card wrapper for charts with title and empty state handling.
    private func chartCard<Content: View>(
        title: String,
        isEmpty: Bool,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)

            if isEmpty {
                noDataPlaceholder
            } else {
                content()
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.platformControlBackground)
        )
    }


    private var noDataPlaceholder: some View {
        VStack(spacing: 8) {
            Image(systemName: "chart.bar.xaxis")
                .font(.title)
                .foregroundColor(.secondary.opacity(0.4))
            Text("No data available")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(height: 200)
        .frame(maxWidth: .infinity)
    }


    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "chart.bar.fill")
                .font(.system(size: 56))
                .foregroundColor(.secondary.opacity(0.4))

            Text("No Dashboard Data")
                .font(.title3)
                .fontWeight(.medium)

            Text("Import data and run the ETL pipeline to see charts and metrics here.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 400)
        }
    }


    private func errorView(message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.orange)
            Text("Failed to Load Dashboard")
                .font(.title3)
                .fontWeight(.medium)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button("Retry") {
                viewModel.fetchAll()
            }
            .buttonStyle(.bordered)
        }
        .padding()
    }


    /// Convert "2024-10" to "Oct 24" for compact axis labels.
    private func abbreviateMonth(_ yearMonth: String) -> String {
        let parts = yearMonth.split(separator: "-")
        guard parts.count == 2,
              let monthNum = Int(parts[1]),
              monthNum >= 1 && monthNum <= 12 else {
            return yearMonth
        }
        let monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
                          "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let yearSuffix = String(parts[0].suffix(2))
        return "\(monthNames[monthNum - 1]) \(yearSuffix)"
    }


    private var insightSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "lightbulb.fill")
                    .foregroundColor(.yellow)
                Text("Business Insight")
                    .font(.headline)

                if let label = viewModel.insightSourceLabel, !label.isEmpty {
                    insightSourceBadge(
                        label: label,
                        isAI: viewModel.insightIsAI
                    )
                }

                Spacer()

                Button {
                    viewModel.regenerateInsight()
                } label: {
                    Label("Regenerate", systemImage: "arrow.clockwise")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(viewModel.isLoadingInsight)
            }

            if viewModel.isLoadingInsight {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Generating insight...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            } else if let insight = viewModel.insightText {
                Text(insight)
                    .font(.subheadline)
                    .foregroundColor(.primary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("No insight available yet. Please run ETL first.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .italic()
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.platformControlBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.yellow.opacity(0.2), lineWidth: 1)
        )
    }

    /// A small pill badge showing the insight source.
    private func insightSourceBadge(label: String, isAI: Bool) -> some View {
        let color: Color = isAI ? .purple : .gray
        let icon = isAI ? "sparkles" : "gearshape.fill"

        return HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9))
            Text(label)
                .font(.system(size: 10, weight: .medium))
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(color.opacity(0.12))
        .foregroundColor(color)
        .clipShape(Capsule())
    }
}
