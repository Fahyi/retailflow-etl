import Foundation

/// ViewModel for AssistantView.
///
/// Sends user messages to POST /assistant/chat on the backend.
/// The backend handles guardrails, provider selection, and fallback.
/// This ViewModel only manages UI state and chat history.
@MainActor
class AssistantViewModel: ObservableObject {


    @Published var messages: [ChatMessage] = []
    @Published var inputText: String = ""
    @Published var isLoading: Bool = false

    /// True once the backend has confirmed data is available (first successful chat).
    @Published private(set) var hasData: Bool = false


    /// Keeps the last N turns to send as history. Capped to avoid large payloads.
    private var chatHistory: [AIChatMessage] = []
    private let maxHistoryTurns = 6


    let suggestedPrompts: [SuggestedPrompt] = [
        SuggestedPrompt(label: "Total revenue",       icon: "dollarsign.circle",          question: "What is my total revenue?"),
        SuggestedPrompt(label: "Best-selling product", icon: "star.fill",                  question: "What is my best-selling product?"),
        SuggestedPrompt(label: "Top category",         icon: "tag.fill",                   question: "Which category performs best?"),
        SuggestedPrompt(label: "Restock suggestion",   icon: "shippingbox.fill",           question: "What product should I restock?"),
        SuggestedPrompt(label: "Monthly trend",        icon: "chart.line.uptrend.xyaxis",  question: "Did revenue increase this month?"),
    ]


    func onAppear() {
        guard messages.isEmpty else { return }
        messages.append(ChatMessage(
            role: .assistant,
            text: "👋 Hi! I'm your RetailFlow Assistant. Ask me anything about your sales performance, products, categories, or customers.",
            source: .backend
        ))
    }


    func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        messages.append(ChatMessage(role: .user, text: text))
        inputText = ""
        isLoading = true

        Task {
            // 1. Guardrail Check
            if let blockedReply = AssistantGuardrail.checkPrompt(text) {
                messages.append(ChatMessage(role: .assistant, text: blockedReply, source: .guardrail))
                hasData = true
                isLoading = false
                return
            }
            
            // 2. Fetch context
            do {
                let summary = try? await APIService.shared.getDashboardSummary()
                let products = try? await APIService.shared.getSalesByProduct()
                let categories = try? await APIService.shared.getSalesByCategory()
                
                let contextStr = "Revenue: \(summary?.total_revenue ?? 0). Orders: \(summary?.total_orders ?? 0). Top Product: \(products?.first?.product_name ?? "None")."
                
                let reply: String
                let source: ChatMessage.Source
                
                // 3. Apple Foundation Models
                do {
                    reply = try await FoundationModelService.shared.chat(message: text, context: contextStr, history: chatHistory)
                    source = .backend // or .ai, but keeping existing ChatMessage.Source
                } catch {
                    // 4. Rule-based Fallback
                    reply = await RuleBasedFallbackService.shared.chat(
                        message: text,
                        summary: summary,
                        topProducts: products ?? [],
                        topCategories: categories ?? []
                    )
                    source = .backend
                }

                messages.append(ChatMessage(role: .assistant, text: reply, source: source))

                // Append to history (user turn + assistant turn)
                chatHistory.append(AIChatMessage(role: "user", content: text))
                chatHistory.append(AIChatMessage(role: "assistant", content: reply))

                // Keep history bounded
                if chatHistory.count > maxHistoryTurns * 2 {
                    chatHistory.removeFirst(2)
                }

                hasData = true
            }
            isLoading = false
        }
    }

    func sendSuggestedPrompt(_ prompt: SuggestedPrompt) {
        inputText = prompt.question
        sendMessage()
    }

    func refreshData() {
        // No local data to refresh — backend handles all data access.
        // Sending a lightweight ping to confirm connectivity.
        Task {
            let ok = await APIService.shared.healthCheck()
            hasData = ok
        }
    }
}


struct SuggestedPrompt: Identifiable {
    let id = UUID()
    let label: String
    let icon: String
    let question: String
}
