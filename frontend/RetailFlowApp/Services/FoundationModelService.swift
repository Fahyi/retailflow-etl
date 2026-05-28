import Foundation

/// Service to interface with Apple Foundation Models natively.
/// In a real implementation on iOS 18/macOS 15, this would use `NaturalLanguage`
/// or `CoreML` GenAI APIs. Here, we mock it to throw an error, triggering the fallback.
actor FoundationModelService {
    static let shared = FoundationModelService()
    
    private init() {}
    
    enum FoundationModelError: Error {
        case notAvailable
    }
    
    func generateInsight(context: String) async throws -> String {
        // Mocking unavailability to trigger rule-based fallback
        throw FoundationModelError.notAvailable
    }
    
    func chat(message: String, context: String, history: [AIChatMessage]) async throws -> String {
        // Mocking unavailability to trigger rule-based fallback
        throw FoundationModelError.notAvailable
    }
}
