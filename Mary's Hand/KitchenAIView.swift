import SwiftUI
import SwiftData
import AVFoundation

// MARK: - Models
struct ChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
    let type: MessageType
    var isError: Bool = false
}

enum MessageType: Equatable {
    case text
}

// MARK: - Main View
@MainActor
struct KitchenAIView: View {
    @EnvironmentObject var appState: AppState
    @Query private var foodItems: [FoodItem]
    @Query private var events: [VolunteerEvent]

    @State private var inputText: String = ""
    @State private var isLoading: Bool = false
    @State private var messages: [ChatMessage] = []
    @State private var conversationHistory: [[String: String]] = []
    @State private var lastFailedPrompt: String?
    @State private var speechSynthesizer = AVSpeechSynthesizer()

    // MARK: - Dynamic System Prompt

    private var systemPrompt: String {
        let postedItems = foodItems.filter { $0.status == .available && $0.postedByName == appState.userName }
        let postedTitles = postedItems.map(\.title)

        let availableItems = foodItems.filter { $0.status == .available }
        let availableTitles = availableItems.map(\.title)

        let claimedItems = foodItems.filter { $0.status == .claimed }
        let claimedTitles = claimedItems.map(\.title)

        let signedUpEvents = events.filter { $0.isSignedUp }
        let eventTitles = signedUpEvents.map(\.title)

        var context = """
        You are 'Mary's Kitchen AI', a warm and helpful assistant for food rationing, preservation, and meal planning. You help students and low-income residents in the Daytona Beach / BCU area. \
        Keep answers concise (under 80 words usually) and structured. If asked for a ration plan, provide a numbered list. If asked for storage tips, provide bullet points. \
        IMPORTANT: When the user's question is vague or you need more details to give a great answer, ask 1-2 short follow-up questions before answering. \
        For example, if someone says "help me plan meals" — ask how many days, budget, dietary restrictions, and what they already have. \
        Be conversational and supportive, not robotic. Use the user's name (\(appState.userName)) occasionally.
        """

        context += "\n\nThe user has posted: \(postedTitles.isEmpty ? "nothing yet" : postedTitles.joined(separator: ", "))."
        context += " Available nearby: \(availableTitles.isEmpty ? "nothing right now" : availableTitles.joined(separator: ", "))."
        context += " Recently claimed: \(claimedTitles.isEmpty ? "none" : claimedTitles.joined(separator: ", "))."

        if !eventTitles.isEmpty {
            context += " Signed-up events: \(eventTitles.joined(separator: ", "))."
        }

        return context
    }

    var body: some View {
        ZStack {
            Color.clear.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("Mary's Kitchen AI")
                        .font(.title2.bold())
                        .glassText()
                    Spacer()
                    Button {
                        clearChat()
                    } label: {
                        Image(systemName: "trash")
                            .font(.title2)
                            .foregroundStyle(Color.sunGold)
                    }
                    .accessibilityLabel("Clear chat history")
                    Image(systemName: "sparkles")
                        .font(.title)
                        .foregroundStyle(Color.sunGold)
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 10)

                // Quick Action Chips (only show once conversation has started)
                if !messages.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(["Ration Plan", "Storage Tips", "Cheap Meals", "What's in Season?"], id: \.self) { action in
                                Button {
                                    sendMessage(text: action)
                                } label: {
                                    Text(action)
                                        .font(.caption.bold())
                                        .foregroundStyle(Color.textPrimary)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(Color.surfaceSecondary)
                                        .clipShape(Capsule())
                                        .overlay(
                                            Capsule().stroke(Color.borderSubtle, lineWidth: 1)
                                        )
                                }
                                .accessibilityHint("Double tap to ask Mary about this")
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.bottom, 15)
                }

                // Chat Scroll
                ScrollViewReader { proxy in
                    ScrollView {
                        if messages.isEmpty && !isLoading {
                            // MARK: Empty state — centered sample questions
                            VStack(spacing: 24) {
                                Spacer(minLength: 80)

                                Image(systemName: "sparkles")
                                    .font(.system(size: 40))
                                    .foregroundStyle(Color.sunGold.opacity(0.6))

                                Text("Ask Mary anything")
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(Color.textPrimary)

                                Text("I can help with meal planning, storage tips, and making the most of your food.")
                                    .font(.subheadline)
                                    .foregroundStyle(Color.textSecondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 32)

                                VStack(spacing: 10) {
                                    ForEach([
                                        ("fork.knife", "I have rice, beans, and an onion — what can I make?"),
                                        ("refrigerator.fill", "How do I keep fruit fresh longer in a dorm fridge?"),
                                        ("calendar", "Help me plan meals for the week with $20"),
                                        ("leaf.fill", "What produce is in season in Florida right now?")
                                    ], id: \.1) { icon, question in
                                        Button {
                                            sendMessage(text: question)
                                        } label: {
                                            HStack(spacing: 12) {
                                                Image(systemName: icon)
                                                    .font(.subheadline)
                                                    .foregroundStyle(Color.sunGold)
                                                    .frame(width: 24)
                                                Text(question)
                                                    .font(.subheadline)
                                                    .foregroundStyle(Color.textPrimary)
                                                    .multilineTextAlignment(.leading)
                                                Spacer()
                                                Image(systemName: "arrow.up.circle.fill")
                                                    .font(.body)
                                                    .foregroundStyle(Color.sunGold.opacity(0.5))
                                            }
                                            .padding(14)
                                            .background(Color.surfaceSecondary.opacity(0.6))
                                            .clipShape(RoundedRectangle(cornerRadius: 14))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 14)
                                                    .stroke(Color.borderSubtle, lineWidth: 1)
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal, 16)

                                Spacer(minLength: 60)
                            }
                            .frame(maxWidth: .infinity)
                        } else {
                            VStack(spacing: 20) {
                                ForEach(messages) { message in
                                    MessageBubble(message: message) {
                                        retryLastMessage()
                                    } onSpeak: { text in
                                        speechSynthesizer.stopSpeaking(at: .immediate)
                                        let utterance = AVSpeechUtterance(string: text)
                                        utterance.rate = 0.5
                                        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
                                        speechSynthesizer.speak(utterance)
                                    }
                                    .transition(.asymmetric(
                                        insertion: .move(edge: message.isUser ? .trailing : .leading)
                                            .combined(with: .opacity),
                                        removal: .opacity
                                    ))
                                }

                                if isLoading {
                                    HStack {
                                        TypingIndicator()
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 12)
                                            .background(Color.surfaceSecondary)
                                            .clipShape(RoundedRectangle(cornerRadius: 15))
                                        Spacer()
                                    }
                                    .id("typing")
                                }
                            }
                            .padding()
                            .padding(.bottom, 10)
                        }
                    }
                    .onChange(of: messages.count) {
                        if let last = messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                    .onChange(of: isLoading) {
                        if isLoading {
                            withAnimation { proxy.scrollTo("typing", anchor: .bottom) }
                        }
                    }
                }

                // Input Area
                HStack {
                    TextField("Ask about rations or storage...", text: $inputText)
                        .textFieldStyle(.plain)
                        .padding(12)
                        .background(Color.surfaceSecondary.opacity(0.8))
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .foregroundStyle(Color.textPrimary)
                        .tint(Color.sunGold)

                    Button {
                        sendMessage(text: inputText)
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(Color.sunGold)
                    }
                    .accessibilityLabel("Send message")
                    .disabled(inputText.isEmpty || isLoading)
                }
                .padding()
                .glassContainer(cornerRadius: 30)
                .padding(.horizontal)
                .padding(.bottom, 8)
            }
        }
        .onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
    }

    private func sendMessage(text: String) {
        let prompt = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty else { return }

        let userMsg = ChatMessage(text: prompt, isUser: true, type: .text)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            messages.append(userMsg)
        }
        inputText = ""
        lastFailedPrompt = prompt

        conversationHistory.append(["role": "user", "content": prompt])
        isLoading = true

        Task {
            do {
                let responseText = try await OpenAIService.sendMessage(
                    messages: conversationHistory,
                    systemPrompt: systemPrompt
                )
                isLoading = false
                let aiMsg = ChatMessage(text: responseText, isUser: false, type: .text)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    messages.append(aiMsg)
                }
                conversationHistory.append(["role": "assistant", "content": responseText])
                if conversationHistory.count > 40 {
                    conversationHistory = Array(conversationHistory.suffix(30))
                }
                lastFailedPrompt = nil
                UIAccessibility.post(notification: .announcement, argument: "Response received")
            } catch {
                isLoading = false
                let errorText: String
                if error is URLError {
                    errorText = "No internet connection."
                } else {
                    errorText = "Something went wrong. Tap to retry."
                }
                let errorMsg = ChatMessage(
                    text: errorText,
                    isUser: false,
                    type: .text,
                    isError: true
                )
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    messages.append(errorMsg)
                }
            }
        }
    }

    private func retryLastMessage() {
        guard let prompt = lastFailedPrompt else { return }
        if let lastMsg = messages.last, lastMsg.isError {
            withAnimation { messages.removeLast() }
        }

        isLoading = true

        Task {
            do {
                let responseText = try await OpenAIService.sendMessage(
                    messages: conversationHistory,
                    systemPrompt: systemPrompt
                )
                isLoading = false
                let aiMsg = ChatMessage(text: responseText, isUser: false, type: .text)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    messages.append(aiMsg)
                }
                conversationHistory.append(["role": "assistant", "content": responseText])
                if conversationHistory.count > 40 {
                    conversationHistory = Array(conversationHistory.suffix(30))
                }
                lastFailedPrompt = nil
            } catch {
                isLoading = false
                let errorText: String
                if error is URLError {
                    errorText = "No internet connection."
                } else {
                    errorText = "Something went wrong. Tap to retry."
                }
                let errorMsg = ChatMessage(
                    text: errorText,
                    isUser: false,
                    type: .text,
                    isError: true
                )
                messages.append(errorMsg)
            }
        }
    }

    private func clearChat() {
        messages = []
        conversationHistory = []
        lastFailedPrompt = nil
    }
}

struct MessageBubble: View {
    let message: ChatMessage
    var onRetry: (() -> Void)?
    var onSpeak: ((String) -> Void)?

    var body: some View {
        HStack {
            if message.isUser { Spacer() }

            VStack(alignment: message.isUser ? .trailing : .leading) {
                if message.isError {
                    Button {
                        onRetry?()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(Color.sunGold)
                            Text(message.text)
                        }
                        .padding()
                        .background(Color.red.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 15))
                        .overlay(
                            RoundedRectangle(cornerRadius: 15)
                                .stroke(Color.red.opacity(0.3), lineWidth: 1)
                        )
                        .foregroundStyle(Color.textPrimary)
                    }
                } else {
                    HStack(alignment: .top, spacing: 6) {
                        Text(message.text)
                            .padding()
                            .background(message.isUser ? Color.bcuMaroon : Color.surfaceSecondary)
                            .clipShape(RoundedRectangle(cornerRadius: 15))
                            .foregroundStyle(Color.textPrimary)
                            .accessibilityLabel(message.isUser ? "You said: \(message.text)" : "Mary said: \(message.text)")

                        if !message.isUser {
                            Button {
                                onSpeak?(message.text)
                            } label: {
                                Image(systemName: "speaker.wave.2.fill")
                                    .font(.caption)
                                    .foregroundStyle(Color.sunGold)
                                    .padding(8)
                                    .background(Color.surfaceSecondary)
                                    .clipShape(Circle())
                            }
                            .accessibilityLabel("Read aloud")
                        }
                    }
                }
            }

            if !message.isUser { Spacer() }
        }
    }
}

#Preview {
    KitchenAIView()
}
