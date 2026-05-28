import SwiftUI

/// Chat-style interface for the RetailFlow Assistant.
///
/// Displays a scrollable message list with differentiated user and assistant
/// bubbles, suggested prompt chips, a text input field, and a send button.
/// Shows a loading indicator when the assistant is generating a response.
struct AssistantView: View {
    @StateObject private var viewModel = AssistantViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Header
            assistantHeader

            Divider()

            // Messages
            messagesArea

            // Suggested prompts (shown when there are few messages)
            if viewModel.messages.count <= 2 {
                suggestedPromptsBar
            }

            Divider()

            // Input bar
            inputBar
        }
        .background(Color.platformWindowBackground)
        .onAppear {
            viewModel.onAppear()
        }
    }


    private var assistantHeader: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hue: 0.58, saturation: 0.7, brightness: 0.9),
                                Color(hue: 0.72, saturation: 0.6, brightness: 0.85)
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

                    Text(viewModel.hasData ? "Connected to dashboard data" : "Loading data…")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            Button(action: { viewModel.refreshData() }) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            
            
            .buttonStyle(.plain)
            .help("Refresh dashboard data")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(Color.platformControlBackground.opacity(0.5))
    }


    private var messagesArea: some View {
        ScrollViewReader { scrollProxy in
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(viewModel.messages) { message in
                        MessageBubbleView(message: message)
                            .id(message.id)
                    }

                    if viewModel.isLoading {
                        typingIndicator
                            .id("typing-indicator")
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .onChange(of: viewModel.messages.count) {
                withAnimation(.easeOut(duration: 0.3)) {
                    if let lastMessage = viewModel.messages.last {
                        scrollProxy.scrollTo(lastMessage.id, anchor: .bottom)
                    }
                }
            }
            .onChange(of: viewModel.isLoading) {
                if viewModel.isLoading {
                    withAnimation(.easeOut(duration: 0.3)) {
                        scrollProxy.scrollTo("typing-indicator", anchor: .bottom)
                    }
                }
            }
        }
    }


    private var typingIndicator: some View {
        HStack(alignment: .bottom, spacing: 12) {
            assistantAvatar

            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(Color.secondary.opacity(0.5))
                        .frame(width: 8, height: 8)
                        .scaleEffect(1.0)
                        .animation(
                            .easeInOut(duration: 0.6)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.2),
                            value: viewModel.isLoading
                        )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.platformControlBackground)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

            Spacer(minLength: 60)
        }
        .transition(.opacity.combined(with: .move(edge: .bottom)))
    }

    private var assistantAvatar: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hue: 0.58, saturation: 0.7, brightness: 0.9),
                            Color(hue: 0.72, saturation: 0.6, brightness: 0.85)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 28, height: 28)

            Image(systemName: "sparkles")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
        }
    }


    private var suggestedPromptsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(viewModel.suggestedPrompts) { prompt in
                    Button(action: {
                        viewModel.sendSuggestedPrompt(prompt)
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: prompt.icon)
                                .font(.system(size: 12))
                            Text(prompt.label)
                                .font(.system(size: 13, weight: .medium))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(Color.platformControlBackground)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(Color.secondary.opacity(0.2), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(.primary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
    }


    private var inputBar: some View {
        HStack(spacing: 12) {
            TextField("Ask about your sales performance…", text: $viewModel.inputText)
                .textFieldStyle(.plain)
                .font(.body)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.platformControlBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(Color.secondary.opacity(0.2), lineWidth: 1)
                )
                .onSubmit {
                    viewModel.sendMessage()
                }

            Button(action: { viewModel.sendMessage() }) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                    ? [Color.secondary.opacity(0.3), Color.secondary.opacity(0.3)]
                                    : [
                                        Color(hue: 0.58, saturation: 0.7, brightness: 0.9),
                                        Color(hue: 0.72, saturation: 0.6, brightness: 0.85)
                                    ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 36, height: 36)

                    Image(systemName: "arrow.up")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            .buttonStyle(.plain)
            .disabled(viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isLoading)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(Color.platformControlBackground.opacity(0.5))
    }
}


/// A single chat bubble for either a user or assistant message.
struct MessageBubbleView: View {
    let message: ChatMessage

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            if message.role == .user {
                Spacer(minLength: 60)
                userBubble
            } else {
                assistantBubble
                Spacer(minLength: 60)
            }
        }
    }

    private var userBubble: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text(message.text)
                .font(.body)
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    LinearGradient(
                        colors: [
                            Color(hue: 0.58, saturation: 0.7, brightness: 0.9),
                            Color(hue: 0.65, saturation: 0.6, brightness: 0.85)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(ChatBubbleShape(isUser: true))

            Text(formatTime(message.timestamp))
                .font(.system(size: 10))
                .foregroundColor(.secondary)
        }
    }

    private var assistantBubble: some View {
        HStack(alignment: .bottom, spacing: 10) {
            // Avatar
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hue: 0.58, saturation: 0.7, brightness: 0.9),
                                Color(hue: 0.72, saturation: 0.6, brightness: 0.85)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 28, height: 28)

                Image(systemName: "sparkles")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(message.text)
                    .font(.body)
                    .foregroundColor(.primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.platformControlBackground)
                    .clipShape(ChatBubbleShape(isUser: false))

                HStack(spacing: 8) {
                    Text(formatTime(message.timestamp))
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)

                    if let source = message.source {
                        HStack(spacing: 3) {
                            Image(systemName: source == .guardrail ? "shield.fill" : "sparkles")
                                .font(.system(size: 8))
                            Text(source.rawValue)
                                .font(.system(size: 10))
                        }
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(Color.secondary.opacity(0.1))
                        )
                    }
                }
            }
        }
    }

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
}


/// Custom shape for chat bubbles with a tail on the appropriate side.
struct ChatBubbleShape: Shape {
    let isUser: Bool

    func path(in rect: CGRect) -> Path {
        let radius: CGFloat = 18
        let tailSize: CGFloat = 6

        var path = Path()

        if isUser {
            // User bubble: rounded with tail on bottom-right
            path.addRoundedRect(
                in: CGRect(x: rect.minX, y: rect.minY,
                           width: rect.width - tailSize, height: rect.height),
                cornerSize: CGSize(width: radius, height: radius),
                style: .continuous
            )
        } else {
            // Assistant bubble: rounded with tail on bottom-left
            path.addRoundedRect(
                in: CGRect(x: rect.minX + tailSize, y: rect.minY,
                           width: rect.width - tailSize, height: rect.height),
                cornerSize: CGSize(width: radius, height: radius),
                style: .continuous
            )
        }

        return path
    }
}

