import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var assistant: AssistantViewModel
    @FocusState private var inputFocused: Bool
    @State private var showingConnectionSettings = false

    private let quickActions = ["Summarise my day", "Create a reminder", "Think through an idea"]

    var body: some View {
        ZStack {
            Color(red: 0.025, green: 0.04, blue: 0.075).ignoresSafeArea()
            VStack(spacing: 0) {
                header
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 18) {
                            coreOrb
                            Text(assistant.status)
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .tracking(2.4)
                                .foregroundStyle(.cyan.opacity(0.8))
                            if assistant.messages.count <= 1 {
                                quickActionPanel
                            }
                            LazyVStack(spacing: 14) {
                                ForEach(assistant.messages) { message in
                                    MessageBubble(message: message)
                                        .id(message.id)
                                }
                                if assistant.isThinking {
                                    HStack {
                                        ProgressView().tint(.cyan)
                                        Text("JARVIS is thinking…")
                                            .font(.caption).foregroundStyle(.white.opacity(0.6))
                                        Spacer()
                                    }.padding(.horizontal)
                                }
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 20)
                    }
                    .onChange(of: assistant.messages.count) { _, _ in
                        if let last = assistant.messages.last { withAnimation { proxy.scrollTo(last.id, anchor: .bottom) } }
                    }
                }
                composer
            }
        }
        .sheet(isPresented: $showingConnectionSettings) {
            ConnectionSettingsView()
        }
        .alert("Voice input", isPresented: Binding(
            get: { assistant.voice.authorizationMessage != nil },
            set: { if !$0 { assistant.voice.authorizationMessage = nil } }
        )) {
            Button("OK", role: .cancel) { assistant.voice.authorizationMessage = nil }
        } message: {
            Text(assistant.voice.authorizationMessage ?? "")
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("J.A.R.V.I.S")
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .tracking(3).foregroundStyle(.white)
                Text("PERSONAL INTELLIGENCE")
                    .font(.system(size: 8, weight: .medium, design: .monospaced))
                    .tracking(2).foregroundStyle(.cyan.opacity(0.7))
            }
            Spacer()
            Button {
                showingConnectionSettings = true
            } label: {
                Image(systemName: "network")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.cyan)
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.07), in: Circle())
            }
            .accessibilityLabel("Connection settings")
            Button {
                assistant.clearConversation()
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.8))
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.07), in: Circle())
            }
            .accessibilityLabel("Clear conversation")
        }
        .padding(.horizontal, 22).padding(.top, 12).padding(.bottom, 10)
    }

    private var coreOrb: some View {
        ZStack {
            Circle().fill(Color.cyan.opacity(0.035)).frame(width: 190, height: 190)
                .overlay(Circle().stroke(.cyan.opacity(0.12), lineWidth: 1))
            Circle().fill(Color.blue.opacity(0.07)).frame(width: 145, height: 145)
                .overlay(Circle().stroke(.cyan.opacity(0.25), lineWidth: 1))
            Circle().fill(
                RadialGradient(colors: [.cyan.opacity(0.8), .blue.opacity(0.45), .indigo.opacity(0.2)], center: .center, startRadius: 2, endRadius: 65)
            )
            .frame(width: 92, height: 92)
            .overlay(Circle().stroke(.white.opacity(0.5), lineWidth: 1))
            .shadow(color: .cyan.opacity(0.55), radius: 24)
            Image(systemName: "waveform")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(.white)
        }
        .frame(height: 190)
        .padding(.top, 8)
        .accessibilityLabel("JARVIS assistant visualizer")
    }

    private var quickActionPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("HOW CAN I ASSIST?")
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .tracking(1.8).foregroundStyle(.white.opacity(0.5))
            ForEach(quickActions, id: \.self) { action in
                Button {
                    Task { await assistant.send(action) }
                } label: {
                    HStack {
                        Text(action).font(.system(size: 13, weight: .medium))
                        Spacer()
                        Image(systemName: "arrow.up.right").font(.caption)
                    }
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(14)
                    .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 13))
                    .overlay(RoundedRectangle(cornerRadius: 13).stroke(.white.opacity(0.08), lineWidth: 1))
                }
            }
        }
        .padding(.vertical, 6)
    }

    private var composer: some View {
        HStack(spacing: 10) {
            Button {
                if assistant.voice.isRecording {
                    assistant.voice.stopRecording()
                } else {
                    Task {
                        await assistant.voice.startRecording { transcript in
                            assistant.input = transcript
                        }
                    }
                }
            } label: {
                Image(systemName: assistant.voice.isRecording ? "stop.fill" : "mic.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(assistant.voice.isRecording ? .black : .cyan)
                    .frame(width: 44, height: 44)
                    .background(assistant.voice.isRecording ? Color.cyan : Color.cyan.opacity(0.12), in: Circle())
            }
            .accessibilityLabel(assistant.voice.isRecording ? "Stop voice input" : "Start voice input")

            TextField("Ask JARVIS anything…", text: $assistant.input, axis: .vertical)
                .font(.system(size: 14))
                .foregroundStyle(.white)
                .lineLimit(1...4)
                .focused($inputFocused)
                .submitLabel(.send)
                .onSubmit { Task { await assistant.send() } }

            Button {
                Task { await assistant.send() }
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 36, height: 36)
                    .background(Color.cyan, in: Circle())
            }
            .disabled(assistant.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || assistant.isThinking)
            .opacity(assistant.input.isEmpty ? 0.4 : 1)
            .accessibilityLabel("Send message")
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(Color(red: 0.06, green: 0.085, blue: 0.13))
        .overlay(alignment: .top) { Rectangle().fill(.white.opacity(0.08)).frame(height: 1) }
    }
}

private struct MessageBubble: View {
    let message: ChatMessage
    private var isUser: Bool { message.role == .user }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 42) }
            Text(message.text)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.92))
                .padding(14)
                .background(
                    isUser ? Color.blue.opacity(0.35) : Color.white.opacity(0.06),
                    in: RoundedRectangle(cornerRadius: 16)
                )
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(isUser ? .cyan.opacity(0.18) : .white.opacity(0.07), lineWidth: 1))
            if !isUser { Spacer(minLength: 30) }
        }
    }
}
