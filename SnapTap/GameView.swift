import SwiftUI
import UIKit   // for haptics

enum GamePhase { case idle, waiting, live, result }

struct GameView: View {
    @State private var phase: GamePhase = .idle
    @State private var bg: Color = .blue.opacity(0.9)
    @State private var prompt: String = "Tap to start"
    @State private var resultText: String = ""
    @State private var startTime: DispatchTime?
    @State private var timerTask: Task<Void, Never>?
    @AppStorage("bestMs") private var bestMs: Int = .max

    var body: some View {
        ZStack {
            bg.ignoresSafeArea()
                .animation(.easeInOut(duration: 0.25), value: bg)

            VStack(spacing: 24) {
                Text("SnapTap")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.white).opacity(0.9)

                if bestMs != .max {
                    Text("Best: \(bestMs) ms")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.85))
                        .transition(.opacity)
                }

                Spacer()

                Text(prompt)
                    .font(.system(size: 32, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24)

                if phase == .result {
                    Text(resultText)
                        .font(.title2).foregroundStyle(.white)
                        .transition(.opacity.combined(with: .scale))
                }

                Spacer()

                Button(action: handleTap) {
                    Text(buttonLabel)
                        .font(.title3.bold())
                        .padding(.horizontal, 28).padding(.vertical, 14)
                        .background(.ultraThinMaterial, in: Capsule())
                }
                .buttonStyle(.plain)
                .tint(.white)
                .padding(.bottom, 40)
            }
            .padding(.top, 32)
        }
        .onDisappear { timerTask?.cancel() }
    }

    private var buttonLabel: String {
        switch phase {
        case .idle: return "Start"
        case .waiting: return "… Waiting"
        case .live: return "Tap!"
        case .result: return "Play again"
        }
    }

    private func handleTap() {
        switch phase {
        case .idle, .result:
            startRound()
        case .waiting:
            // tapped too early
            timerTask?.cancel()
            phase = .result
            bg = .red.opacity(0.9)
            prompt = "Too soon!"
            resultText = "Wait for green"
            notifyHaptic(.error)
        case .live:
            finishRound()
        }
    }

    private func startRound() {
        phase = .waiting
        prompt = "Get ready…"
        resultText = ""
        bg = .blue.opacity(0.9)
        impactHaptic(.light) // neutral "start" feel

        // random delay 0.8–2.2s
        let delay = Double.random(in: 0.8...2.2)
        timerTask?.cancel()
        timerTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard !Task.isCancelled else { return }
            phase = .live
            bg = .green.opacity(0.9)
            prompt = "TAP!"
            startTime = .now()
            notifyHaptic(.success)
        }
    }

    private func finishRound() {
        guard let start = startTime else { return }
        let end = DispatchTime.now()
        let nanos = end.uptimeNanoseconds - start.uptimeNanoseconds
        let ms = Int(Double(nanos) / 1_000_000)

        phase = .result
        bg = .purple.opacity(0.9)
        prompt = "Nice!"
        resultText = "\(ms) ms"
        if ms < bestMs { bestMs = ms }
        impactHaptic(.heavy)
    }

    // MARK: - Haptics
    private func notifyHaptic(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(type) // .success / .warning / .error
    }

    private func impactHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let gen = UIImpactFeedbackGenerator(style: style) // .light / .medium / .heavy / .rigid / .soft
        gen.impactOccurred()
    }
}

#Preview {
    GameView()
}
