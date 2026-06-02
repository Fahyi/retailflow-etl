import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif


/// Provides on-device AI insight generation using Apple Foundation Models.
///
/// Uses `#available(macOS 26, *)` to check for framework availability at
/// runtime. On macOS versions below 26, all calls gracefully fall back
/// to the rule-based engine. The app targets macOS 14 and remains fully
/// functional without Foundation Models.
actor FoundationModelService {

    static let shared = FoundationModelService()

    private init() {}

    enum FoundationModelError: Error {
        case notAvailable
        case generationFailed(String)
    }

    /// Whether Apple Foundation Models are available on this device.
    var isAvailable: Bool {
        if #available(macOS 26, *) {
            return true
        }
        return false
    }

    /// Generate an insight for the given topic using Apple Foundation Models.
    ///
    /// - Parameters:
    ///   - topic: The assistant topic to generate insight for.
    ///   - context: The structured business context with all dashboard metrics.
    /// - Returns: The generated insight text.
    /// - Throws: `FoundationModelError.notAvailable` if FM is not supported,
    ///           `FoundationModelError.generationFailed` if generation fails.
    func generateInsight(topic: AssistantTopic, context: BusinessContext) async throws -> String {
        guard #available(macOS 26, *) else {
            throw FoundationModelError.notAvailable
        }
        return try await _generateWithFoundationModels(topic: topic, context: context)
    }

    /// Generate a dashboard insight summary using Apple Foundation Models.
    ///
    /// - Parameter context: The structured business context.
    /// - Returns: A brief 2-3 sentence business summary.
    /// - Throws: `FoundationModelError` on failure.
    func generateDashboardInsight(context: BusinessContext) async throws -> String {
        guard #available(macOS 26, *) else {
            throw FoundationModelError.notAvailable
        }
        return try await _generateDashboardInsightWithFM(context: context)
    }


    // MARK: - Foundation Models Implementation (macOS 26+)

    @available(macOS 26, *)
    private func _generateWithFoundationModels(topic: AssistantTopic, context: BusinessContext) async throws -> String {
#if canImport(FoundationModels)
        do {
            let session = LanguageModelSession(
                instructions: AssistantTopic.systemPrompt
            )

            let fullPrompt = """
            \(context.toFormattedString())

            USER QUESTION:
            \(topic.promptTemplate)
            """

            let response = try await session.respond(to: fullPrompt)
            let text = response.content.trimmingCharacters(in: .whitespacesAndNewlines)

            guard !text.isEmpty else {
                throw FoundationModelError.generationFailed("Empty response from model")
            }

            return text
        } catch let error as FoundationModelError {
            throw error
        } catch {
            throw FoundationModelError.generationFailed(error.localizedDescription)
        }
#else
        throw FoundationModelError.notAvailable
#endif
    }

    @available(macOS 26, *)
    private func _generateDashboardInsightWithFM(context: BusinessContext) async throws -> String {
#if canImport(FoundationModels)
        do {
            let session = LanguageModelSession(
                instructions: AssistantTopic.systemPrompt
            )

            let prompt = """
            \(context.toFormattedString())

            USER QUESTION:
            Give a brief 2-3 sentence summary of the overall business performance. \
            Include total revenue, order count, and one key observation. \
            End with one short recommendation.
            """

            let response = try await session.respond(to: prompt)
            let text = response.content.trimmingCharacters(in: .whitespacesAndNewlines)

            guard !text.isEmpty else {
                throw FoundationModelError.generationFailed("Empty response from model")
            }

            return text
        } catch let error as FoundationModelError {
            throw error
        } catch {
            throw FoundationModelError.generationFailed(error.localizedDescription)
        }
#else
        throw FoundationModelError.notAvailable
#endif
    }
}
