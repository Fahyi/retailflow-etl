import Foundation

/// ViewModel for the guided assistant panel.
///
/// Manages the business context, topic selection, insight generation,
/// and source tracking. Uses Apple Foundation Models when available
/// with automatic rule-based fallback.
@MainActor
class AssistantViewModel: ObservableObject {

    // MARK: - Published State

    /// The current insight result, or `nil` if no topic has been selected yet.
    @Published var currentInsight: InsightResult?

    /// The topic currently being generated.
    @Published var activeTopic: AssistantTopic?

    /// Loading state for insight generation.
    @Published var isLoading: Bool = false

    /// Whether dashboard data has been loaded.
    @Published var hasData: Bool = false

    /// Error message for backend connectivity issues.
    @Published var errorMessage: String?

    /// Whether Apple Foundation Models are available on this device.
    @Published var isAIAvailable: Bool = false

    // MARK: - Private State

    /// Cached business context — rebuilt on refresh or first load.
    private var context: BusinessContext?


    // MARK: - Lifecycle

    func onAppear() {
        Task {
            await refreshContext()
            isAIAvailable = await FoundationModelService.shared.isAvailable
        }
    }


    // MARK: - Topic Selection

    /// Generate insight for the selected topic.
    func selectTopic(_ topic: AssistantTopic) {
        guard !isLoading else { return }

        activeTopic = topic
        isLoading = true
        errorMessage = nil

        Task {
            // Ensure we have context
            if context == nil || !hasData {
                await refreshContext()
            }

            guard let ctx = context else {
                currentInsight = InsightResult(
                    topic: topic,
                    text: "Unable to connect to the backend. Please make sure the server is running.",
                    source: .guardrail
                )
                isLoading = false
                activeTopic = nil
                return
            }

            // Guardrail check
            let availability = AssistantGuardrail.checkTopicAvailability(topic: topic, context: ctx)
            switch availability {
            case .blocked(let message):
                currentInsight = InsightResult(
                    topic: topic,
                    text: message,
                    source: .guardrail
                )
                isLoading = false
                activeTopic = nil
                return
            case .allowed:
                break
            }

            // Generate insight
            let result = await generateInsight(topic: topic, context: ctx)
            currentInsight = result
            isLoading = false
            activeTopic = nil
        }
    }

    /// Regenerate the current insight for the same topic.
    func regenerate() {
        guard let topic = currentInsight?.topic else { return }
        selectTopic(topic)
    }


    // MARK: - Context Management

    /// Fetch fresh data from the backend and rebuild the context.
    func refreshContext() async {
        let ctx = await BusinessContextBuilder.shared.build()
        context = ctx
        hasData = ctx.hasData
    }

    func refresh() {
        Task {
            await refreshContext()
        }
    }


    // MARK: - Insight Generation

    /// Attempt Apple Foundation Models first, fall back to rule-based.
    private func generateInsight(topic: AssistantTopic, context: BusinessContext) async -> InsightResult {
        // Try Apple Foundation Models
        do {
            let text = try await FoundationModelService.shared.generateInsight(
                topic: topic,
                context: context
            )
            return InsightResult(topic: topic, text: text, source: .appleIntelligence)
        } catch {
            // Fall back to rule-based
            let text = await RuleBasedFallbackService.shared.generateInsight(
                topic: topic,
                context: context
            )
            return InsightResult(topic: topic, text: text, source: .ruleBased)
        }
    }
}
