> Note: This feature was explored but subsequently removed from the active implementation in favor of a simpler native on-device AI implementation with rule-based fallback. It is kept here only as archived design documentation.

# Feature Specification: Configurable AI Provider System

## 1. Feature Overview
The Configurable AI Provider System introduces a flexible architecture for integrating Artificial Intelligence into RetailFlow ETL. It allows users to choose between local, privacy-focused AI inference via Ollama or cloud-based, high-performance models via OpenRouter. This system powers both the Business Insight generation and the new RetailFlow Assistant/Chatbot, providing a seamless and secure AI experience.

## 2. Problem and Motivation
As RetailFlow ETL evolves beyond its MVP, users need richer, more actionable insights and an interactive way to query their data. While the rule-based insight generator provides a solid foundation, it lacks the nuance and adaptability of modern Large Language Models (LLMs). However, users have different needs regarding data privacy and performance. Some prefer keeping all data on-device, while others want access to the latest and most powerful cloud models. A hardcoded AI solution would alienate one of these user segments.

## 3. User Value
- **Flexibility:** Users can choose the AI provider that best fits their privacy requirements and hardware capabilities.
- **Privacy:** Users can opt for local inference (Ollama) to ensure their business data never leaves their machine.
- **Power:** Users can leverage advanced cloud models (OpenRouter) for complex reasoning and better conversational experiences.
- **Reliability:** A robust rule-based fallback ensures that insights remain available even if the selected AI provider fails or is misconfigured.

## 4. Scope
- Integration with Ollama for local LLM inference.
- Integration with OpenRouter for cloud LLM inference.
- Support for Business Insight generation using the chosen provider.
- Support for RetailFlow Assistant / Chatbot interactions using the chosen provider.
- Backend configuration management for selecting the active provider.
- Implementation of safety guardrails before sending requests to AI providers.
- Rule-based fallback mechanism for Business Insights.

## 5. Out of Scope
- Direct communication between the SwiftUI frontend and AI providers.
- Hardcoding API keys in the frontend or backend source code.
- Implementing complex multi-agent workflows.
- Fine-tuning custom LLM models.
- Handling real-time streaming responses (for the initial implementation phase).

## 6. User Flow
1. **Configuration:** The user configures their preferred AI provider (Ollama or OpenRouter) and provides necessary credentials (if using OpenRouter) via a backend `.env` file.
2. **Business Insight:**
   - After a successful ETL run, the SwiftUI app requests a business insight from the backend.
   - The backend checks the configured provider.
   - The backend runs guardrails on the context.
   - The backend requests the insight from the provider.
   - The backend returns the generated text to the frontend.
3. **RetailFlow Assistant:**
   - The user types a question in the chat interface.
   - The SwiftUI app sends the question to the backend.
   - The backend runs guardrails on the question to ensure it's related to the business data.
   - The backend queries the configured provider with the question and relevant context.
   - The backend returns the answer to the frontend.

## 7. Backend Requirements
- The FastAPI backend must act as the sole mediator between the application and the AI providers.
- Provider selection logic and API calls must reside entirely in the backend.
- The backend must handle environment variables securely for API keys.
- The backend must expose generic AI endpoints that abstract away the underlying provider details from the frontend.

## 8. SwiftUI Requirements
- The SwiftUI frontend must **not** contain any logic for communicating directly with Ollama or OpenRouter.
- The frontend must only interact with the local FastAPI backend for AI features.
- The frontend should handle loading states gracefully while waiting for AI responses.
- The frontend should display clear error messages if the AI request fails or is blocked by guardrails.

## 9. AI Provider Architecture
The backend will implement a Provider Interface/Adapter pattern:
- **BaseProvider:** An abstract base class defining standard methods (e.g., `generate_insight`, `answer_question`).
- **OllamaProvider:** Concrete implementation interacting with the local Ollama instance via HTTP. Default endpoint: `http://localhost:11434`.
- **OpenRouterProvider:** Concrete implementation interacting with the OpenRouter API. Requires an API key.
- **ProviderManager:** A factory or service that instantiates and returns the active provider based on the current configuration.

## 10. Guardrail Requirements
- **Pre-flight Checks:** Guardrails must execute **before** any request is dispatched to an AI provider.
- **Relevance Filtering:** Unsupported questions (e.g., "Write a poem", "How do I fix my car?") must be intercepted by the backend.
- **Action:** If a guardrail is triggered, the backend must return a predefined standard response (e.g., "I can only answer questions related to your store's sales data.") and block the request to the AI provider to save tokens/compute.

## 11. Security Requirements
- API keys (like the OpenRouter key) must never be hardcoded in the source code (neither Swift nor Python).
- API keys must be loaded from backend environment variables.
- The `.env` file containing API keys must be excluded from version control (`.gitignore`).
- All communication with OpenRouter must use HTTPS.

## 12. Environment Variable Requirements
- The backend will rely on a `.env` file (parsed using `python-dotenv` or `pydantic-settings`).
- Required variables:
  - `ACTIVE_AI_PROVIDER` (e.g., "ollama", "openrouter", "none")
  - `OPENROUTER_API_KEY` (Required if provider is openrouter)
  - `OLLAMA_BASE_URL` (Optional, defaults to `http://localhost:11434`)
  - `AI_MODEL_NAME` (e.g., "llama3" for Ollama, "anthropic/claude-3-haiku" for OpenRouter)

## 13. API Endpoint Design
- `POST /ai/insight`: Generates a business summary based on current database state.
  - Request: Empty body or configuration overrides.
  - Response: `{ "insight": "String content", "provider_used": "ollama", "is_fallback": false }`
- `POST /ai/chat`: Handles questions from the RetailFlow Assistant.
  - Request: `{ "message": "String question", "history": [...] }`
  - Response: `{ "reply": "String answer", "blocked_by_guardrail": false }`
- `GET /ai/config`: Returns the current active AI configuration (excluding secret keys) so the frontend can display which provider is active.

## 14. Data/Config Model
- **AIConfig Schema:**
  - `provider`: enum (OLLAMA, OPENROUTER, RULE_BASED)
  - `model_name`: str
- **ChatRequest Schema:**
  - `message`: str
  - `conversation_id`: str (optional, for tracking context)
- **ChatResponse Schema:**
  - `reply`: str
  - `error`: str (optional)

## 15. Fallback Behavior
- **Business Insights:** If the active AI provider fails (e.g., Ollama is not running, OpenRouter API is down/rate-limited), the backend must automatically fall back to the existing rule-based string template generator.
- The response should indicate that a fallback was used so the frontend can optionally inform the user.
- **Chatbot:** If the active provider fails, the chatbot should return a standard error message ("I am currently unable to process your request. Please check your AI provider configuration.") as there is no simple rule-based fallback for open-ended chat.

## 16. Error Handling
- **Connection Errors:** E.g., `ConnectionRefusedError` when Ollama is not running. Return a descriptive 503 Service Unavailable or trigger fallback.
- **Authentication Errors:** E.g., 401 from OpenRouter due to invalid API key. Log the error and trigger fallback/return user-friendly message.
- **Guardrail Rejections:** Return a 400 Bad Request or a successful 200 with a standard canned response indicating the request was out of scope.

## 17. Testing Scenarios
1. **Ollama Local Test:** Set provider to 'ollama', verify requests hit local endpoint, verify fallback works if Ollama is killed.
2. **OpenRouter Test:** Set provider to 'openrouter', verify valid API key returns results, verify invalid key triggers fallback.
3. **Guardrail Test:** Send non-business questions ("What is the capital of France?") and verify they are blocked without hitting the AI provider.
4. **Fallback Test:** Force an error in the provider adapter and verify the rule-based insight is returned successfully.
5. **Security Test:** Verify `.env` is ignored by Git and keys are not exposed in any API responses.

## 18. Implementation Phases
1. **Phase 1: Backend Infrastructure & Guardrails**
   - Setup `.env` parsing.
   - Implement Provider Interface and Base/Mock providers.
   - Implement the guardrail logic.
2. **Phase 2: Provider Implementations**
   - Implement `OllamaProvider`.
   - Implement `OpenRouterProvider`.
3. **Phase 3: Insight Integration**
   - Update `POST /ai/insight` (or equivalent) to use the new provider system with the rule-based fallback.
4. **Phase 4: Assistant Integration**
   - Implement `POST /ai/chat` for the RetailFlow Assistant.
5. **Phase 5: Frontend Updates**
   - Update SwiftUI to call the new endpoints and handle responses/loading states.

## 19. Future Improvements
- Add support for response streaming (Server-Sent Events or WebSockets) for a more responsive chat experience.
- Implement a UI configuration screen in the SwiftUI app to allow users to switch providers and enter API keys without editing the backend `.env` file directly.
- Add support for local embeddings and RAG (Retrieval-Augmented Generation) to allow the LLM to query the SQLite database dynamically.
- Add more providers (e.g., OpenAI, Anthropic direct integrations).
