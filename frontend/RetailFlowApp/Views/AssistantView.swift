import SwiftUI

/// Guided assistant panel with topic buttons and insight display.
///
/// Replaces the previous chat-based interface with a card-based
/// guided question panel. Users select from predefined topics to
/// generate data-grounded insights.
struct AssistantView: View {
    @EnvironmentObject private var session: AppSession
    @StateObject private var viewModel = AssistantViewModel()
    @State private var copiedInsightID: UUID?

    var body: some View {
        VStack(spacing: 0) {
            assistantHeader

            Divider()

            if viewModel.hasData {
                ScrollView {
                    VStack(spacing: 24) {
                        topicGrid
                        insightCard
                    }
                    .padding(24)
                }
            } else {
                Spacer()
                noDataState
                Spacer()
            }
        }
        .background(Color.platformWindowBackground)
        .onAppear {
            viewModel.onAppear()
        }
        .onChange(of: session.lastETLCompletedAt) { _ in
            viewModel.refresh()
        }
    }


    // MARK: - Header

    private var assistantHeader: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hue: 0.58, saturation: 0.7, brightness: 0.9),
                                Color(hue: 0.72, saturation: 0.6, brightness: 0.85),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 36, height: 36)

                Image(systemName: "sparkles")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("RetailFlow Assistant")
                    .font(.headline)
                    .fontWeight(.semibold)

                HStack(spacing: 4) {
                    Circle()
                        .fill(viewModel.hasData ? Color.green : Color.orange)
                        .frame(width: 6, height: 6)

                    Text(statusText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            Button(action: { viewModel.refresh() }) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .keyboardShortcut("r", modifiers: .command)
            .help("Refresh dashboard data")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(Color.platformControlBackground.opacity(0.5))
    }

    private var statusText: String {
        if !viewModel.hasData {
            return "No data loaded"
        } else if viewModel.isAIAvailable {
            return "Apple Intelligence available"
        } else {
            return "Connected to dashboard data"
        }
    }


    // MARK: - Topic Grid

    private var topicGrid: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What would you like to know?")
                .font(.title3)
                .fontWeight(.semibold)

            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12),
            ], spacing: 12) {
                ForEach(AssistantTopic.allCases.dropLast()) { topic in
                    topicButton(topic)
                }
            }

            // "What to Focus On" as a full-width button
            if let focusTopic = AssistantTopic.allCases.last {
                topicButton(focusTopic)
            }
        }
    }

    private func topicButton(_ topic: AssistantTopic) -> some View {
        Button(action: { viewModel.selectTopic(topic) }) {
            HStack(spacing: 10) {
                Image(systemName: topic.icon)
                    .font(.system(size: 16))
                    .foregroundColor(iconColor(for: topic))
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 2) {
                    Text(topic.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.primary)
                    Text(topic.description)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                if viewModel.activeTopic == topic && viewModel.isLoading {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary.opacity(0.5))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(buttonBackground(for: topic))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(buttonBorder(for: topic), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isLoading)
    }

    private func iconColor(for topic: AssistantTopic) -> Color {
        switch topic {
        case .salesSummary:        return .blue
        case .topProducts:         return .orange
        case .monthlyTrend:        return .green
        case .topCustomers:        return .purple
        case .categoryPerformance: return .pink
        case .dataQuality:         return .teal
        case .whatToFocus:         return .yellow
        }
    }

    private func buttonBackground(for topic: AssistantTopic) -> Color {
        if viewModel.currentInsight?.topic == topic {
            return iconColor(for: topic).opacity(0.08)
        }
        return Color.platformControlBackground
    }

    private func buttonBorder(for topic: AssistantTopic) -> Color {
        if viewModel.currentInsight?.topic == topic {
            return iconColor(for: topic).opacity(0.3)
        }
        return Color.secondary.opacity(0.15)
    }


    // MARK: - Insight Card

    @ViewBuilder
    private var insightCard: some View {
        if viewModel.isLoading && viewModel.currentInsight == nil {
            loadingCard
        } else if let insight = viewModel.currentInsight {
            insightResultCard(insight)
        } else {
            emptyInsightCard
        }
    }

    private var loadingCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text("Generating insight…")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            // Shimmer placeholder lines
            VStack(alignment: .leading, spacing: 8) {
                shimmerLine(width: 0.9)
                shimmerLine(width: 0.75)
                shimmerLine(width: 0.6)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.platformControlBackground)
        )
    }

    private func shimmerLine(width: Double) -> some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(Color.secondary.opacity(0.1))
            .frame(height: 12)
            .frame(maxWidth: .infinity)
            .scaleEffect(x: width, y: 1, anchor: .leading)
    }

    private func insightResultCard(_ insight: InsightResult) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header with topic and source badge
            HStack(alignment: .center) {
                Image(systemName: insight.topic.icon)
                    .font(.system(size: 14))
                    .foregroundColor(iconColor(for: insight.topic))

                Text(insight.topic.title)
                    .font(.headline)

                sourceBadge(insight.source)

                Spacer()

                // Regenerate button
                Button(action: { viewModel.regenerate() }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isLoading)
                .help("Regenerate insight")

                // Copy button
                Button(action: {
                    #if os(macOS)
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(insight.text, forType: .string)
                    #endif
                    copiedInsightID = insight.id
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                        if copiedInsightID == insight.id {
                            copiedInsightID = nil
                        }
                    }
                }) {
                    Image(systemName: copiedInsightID == insight.id ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(copiedInsightID == insight.id ? .green : .secondary)
                }
                .buttonStyle(.plain)
                .help(copiedInsightID == insight.id ? "Copied" : "Copy to clipboard")
            }

            // Loading overlay for regeneration
            if viewModel.isLoading {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Regenerating…")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            } else {
                // Response text
                Text(insight.text)
                    .font(.body)
                    .foregroundColor(.primary)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }

            // Disclaimer
            Divider()

            HStack(spacing: 4) {
                Image(systemName: "info.circle")
                    .font(.system(size: 10))
                Text("Based on available dashboard data only. Cost, profit, and inventory data not included.")
                    .font(.system(size: 10))
            }
            .foregroundColor(.secondary.opacity(0.7))
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.platformControlBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(
                    insight.source == .guardrail
                        ? Color.orange.opacity(0.3)
                        : iconColor(for: insight.topic).opacity(0.2),
                    lineWidth: 1
                )
        )
        .transition(.opacity.combined(with: .move(edge: .bottom)))
        .animation(.easeOut(duration: 0.3), value: insight.id)
    }

    private func sourceBadge(_ source: InsightResult.Source) -> some View {
        let color: Color
        let icon: String

        switch source {
        case .appleIntelligence:
            color = .purple
            icon = "sparkles"
        case .ruleBased:
            color = .gray
            icon = "gearshape.fill"
        case .guardrail:
            color = .orange
            icon = "shield.fill"
        }

        return HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9))
            Text(source.rawValue)
                .font(.system(size: 10, weight: .medium))
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(color.opacity(0.12))
        .foregroundColor(color)
        .clipShape(Capsule())
    }

    private var emptyInsightCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "text.bubble")
                .font(.system(size: 28))
                .foregroundColor(.secondary.opacity(0.4))

            Text("Select a topic above to generate an insight")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(32)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.platformControlBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.1), lineWidth: 1)
        )
    }


    // MARK: - No Data State

    private var noDataState: some View {
        VStack(spacing: 16) {
            Image(systemName: "chart.bar.fill")
                .font(.system(size: 56))
                .foregroundColor(.secondary.opacity(0.4))

            Text("No Dashboard Data")
                .font(.title3)
                .fontWeight(.medium)

            Text("Import your CSV files and run the ETL pipeline to enable the assistant.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 400)

            Button(action: { viewModel.refresh() }) {
                Label("Retry", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
        }
        .padding(48)
    }
}
