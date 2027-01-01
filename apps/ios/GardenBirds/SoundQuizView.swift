import SwiftUI

struct SoundQuizView: View {
    let day: Garden.Snapshot
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @StateObject private var sound = Listening()
    @State private var quiz: SoundQuiz?
    @State private var loadID = 0
    @State private var problem: String?
    @State private var activity = Date()

    var body: some View {
        GeometryReader { screen in
            let narrow = screen.size.width < 640
            let short = screen.size.height < 500
            let margin: CGFloat = short ? 8 : (narrow ? 16 : 28)
            VStack(spacing: short ? 6 : 14) {
                header(compact: narrow || short)
                GeometryReader { space in
                    ScrollView {
                        Group {
                            if let quiz {
                                if let question = quiz.current {
                                    round(quiz, question: question, size: space.size, narrow: narrow, short: short)
                                } else {
                                    results(quiz, compact: narrow || short)
                                }
                            } else if let problem {
                                ContentUnavailableView {
                                    Label("No quiz just yet", systemImage: "bird.fill")
                                } description: {
                                    Text(problem)
                                } actions: {
                                    Button("Try again", action: restart)
                                        .buttonStyle(.borderedProminent).controlSize(.large).tint(.lagoon)
                                }
                            } else {
                                ProgressView("Finding garden calls…").tint(.lagoon).font(.headline)
                            }
                        }
                        .frame(maxWidth: 1100, minHeight: space.size.height)
                        .frame(maxWidth: .infinity)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .id(quiz?.index)
                }
            }
            .padding(.horizontal, margin)
            .padding(.vertical, short ? 4 : 10)
        }
        .background {
            LinearGradient(colors: [Color(red: 0.75, green: 0.92, blue: 0.92),
                                    Color(red: 0.95, green: 0.97, blue: 0.90), .mist],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        }
        .buttonStyle(.plain)
        .task(id: loadID) {
            do {
                let calls = try await BirdNET.home.quizCalls(birds: day.birds, day: day.day)
                try Task.checkCancellation()
                quiz = SoundQuiz(calls: calls)
            } catch BirdNET.QuizError.tooFewCalls {
                if !Task.isCancelled { problem = "We need clear calls from at least two birds. Go back and swipe to another day." }
            } catch {
                if !Task.isCancelled { problem = "Check your home Wi-Fi and try again." }
            }
        }
        .onChange(of: sound.playing) {
            if let id = sound.playing { quiz?.markHeard(id) }
        }
        .task(id: activity) {
            do {
                try await Task.sleep(for: .seconds(90))
                try Task.checkCancellation()
                dismiss()
            } catch {}
        }
        .simultaneousGesture(DragGesture(minimumDistance: 8).onEnded { _ in activity = Date() })
        .onChange(of: phase) { if phase != .active { sound.stop() } }
        .onDisappear { sound.stop() }
    }

    private func restart() {
        sound.stop()
        activity = Date()
        problem = nil
        quiz = nil
        loadID += 1
    }

    private func listen(_ call: QuizCall) {
        activity = Date()
        sound.toggle(call.clip, audio: call.audio)
    }

    private func header(compact: Bool) -> some View {
        HStack(spacing: compact ? 10 : 16) {
            Button {
                sound.stop()
                dismiss()
            } label: {
                HStack {
                    Image(systemName: "chevron.left")
                    if !compact { Text("All birds") }
                }
                .font(.headline.bold()).frame(minWidth: 46, minHeight: 46)
                .padding(.horizontal, compact ? 0 : 16)
                .background(.white, in: Capsule())
            }
            .accessibilityLabel("All birds").accessibilityIdentifier("closeQuiz")
            Text("Sound quiz")
                .font(.system(size: compact ? 25 : 36, weight: .heavy, design: .rounded))
                .minimumScaleFactor(0.7).lineLimit(1)
            Spacer(minLength: 0)
            if let quiz {
                HStack(spacing: 6) {
                    Image(systemName: "star.fill").foregroundStyle(Color.sunflower)
                    Text("\(quiz.score) / \(quiz.questions.count)").monospacedDigit()
                }
                .font(compact ? .headline : .title2.bold())
                .padding(.horizontal, 14).frame(height: compact ? 42 : 50)
                .background(.white, in: Capsule())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Score: \(quiz.score) out of \(quiz.questions.count)")
                .accessibilityIdentifier("quizScore")
            }
        }
    }

    private func round(_ quiz: SoundQuiz, question q: SoundQuiz.Question,
                       size: CGSize, narrow: Bool, short: Bool) -> some View {
        let rows = narrow || size.height > size.width
        let gap: CGFloat = short ? 8 : (narrow ? 12 : 20)
        // Leave room for two-line names, feedback and the action buttons in the safe area.
        let height: CGFloat
        if rows {
            height = min(narrow ? 118 : 195, max(78, (size.height - (narrow ? 360 : 485)) / 3))
        } else if short {
            height = min(130, max(74, size.height - 145))
        } else {
            height = min(290, max(108, size.height - 485))
        }
        return VStack(spacing: gap) {
            if !short {
                HStack(spacing: 10) {
                    Text("Call \(quiz.index + 1) of \(quiz.questions.count)")
                        .font(.headline).fixedSize().accessibilityIdentifier("callNumber")
                    ForEach(quiz.questions.indices, id: \.self) { index in
                        Capsule().fill(index <= quiz.index ? Color.lagoon : .white)
                            .frame(height: 8)
                    }
                    Text(dayLabel).fixedSize().font(.subheadline.bold()).foregroundStyle(Color.ink.opacity(0.75))
                }
                .frame(maxWidth: 680)
            }
            let layout = short && !narrow
                ? AnyLayout(HStackLayout(spacing: gap)) : AnyLayout(VStackLayout(spacing: gap))
            layout {
                player(q, compact: narrow, short: short)
                    .frame(width: short && !narrow ? size.width * 0.3 : nil)
                let cards = rows ? AnyLayout(VStackLayout(spacing: gap)) : AnyLayout(HStackLayout(spacing: gap))
                cards {
                    ForEach(q.choices) { option in
                        choice(option, question: q, row: rows, height: height, compact: narrow || short)
                    }
                }
            }
            footer(quiz, question: q, compact: narrow || short)
        }
        .padding(.vertical, short ? 0 : 5)
    }

    private var dayLabel: String {
        // Use the original board date even if the garden refreshes while someone is playing.
        let formatter = DateFormatter()
        formatter.timeZone = GardenDay.zone
        formatter.locale = Locale(identifier: "en_AU")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: day.day).map(GardenDay.shortLabel) ?? day.day
    }

    private func player(_ q: SoundQuiz.Question, compact: Bool, short: Bool) -> some View {
        let playing = sound.playing == q.call.clip.id
        let failed = sound.failed == q.call.clip.id
        let size: CGFloat = short ? 56 : (compact ? 70 : 94)
        return Button { listen(q.call) } label: {
            VStack(spacing: short ? 7 : (compact ? 10 : 16)) {
                Text(q.answered ? (q.correct ? "You got it!" : "Listen and compare") : "Which bird is calling?")
                    .font(.system(size: short ? 18 : (compact ? 25 : 34), weight: .heavy, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.68)
                HStack(spacing: short ? 8 : 18) {
                    CallWave(progress: playing ? sound.progress * 2 : 0)
                    Image(systemName: playing ? "stop.fill" : failed ? "arrow.clockwise" : "play.fill")
                        .font(.system(size: size * 0.38, weight: .bold))
                        .offset(x: !playing && !failed ? 2 : 0)
                        .foregroundStyle(Color.ink)
                        .frame(width: size, height: size)
                        .background(Color.sunflower, in: Circle())
                        .shadow(color: .black.opacity(0.12), radius: 4, y: 3)
                    CallWave(progress: playing ? sound.progress * 2 - 1 : 0)
                }
                .frame(maxWidth: 530).frame(height: size)
                Text(playing ? "Stop" : failed ? "Try again" : q.heard || q.answered ? "Play again" : "Play the call")
                    .font(short ? .subheadline.bold() : .headline)
            }
            .foregroundStyle(.white)
            .padding(short ? 10 : (compact ? 16 : 24))
            .frame(maxWidth: .infinity)
            .background(LinearGradient(colors: [Color.lagoon, Color(red: 0.03, green: 0.29, blue: 0.34)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .buttonStyle(CardPress())
        .accessibilityLabel(playing ? "Stop call" : q.heard || q.answered ? "Replay call" : "Play the call")
        .accessibilityIdentifier("quizPlay")
    }

    private func choice(_ option: QuizCall, question q: SoundQuiz.Question, row: Bool,
                        height: CGFloat, compact: Bool) -> some View {
        let answer = q.answered && option.id == q.call.id
        let picked = !answer && option.id == q.guess
        let playing = sound.playing == option.clip.id && q.answered
        let layout = row ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 0))
        return Button {
            if q.answered {
                listen(option)
            } else {
                sound.stop()
                activity = Date()
                quiz?.guess(option.id)
            }
        } label: {
            layout {
                BirdPhoto(bird: option.bird, refreshed: day.updated)
                    .frame(width: row ? height * 1.22 : nil, height: height)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(alignment: .topLeading) {
                        if answer || picked {
                            Image(systemName: answer ? "checkmark" : "xmark")
                                .font(.headline.bold())
                                .frame(width: 32, height: 32)
                                .foregroundStyle(answer ? .white : Color.ink)
                                .background(answer ? Color.lagoon : Color.sunflower, in: Circle())
                                .padding(7)
                        }
                    }
                HStack(spacing: 6) {
                    Text(option.bird.name)
                        .font(.system(size: compact ? 18 : 24, weight: .bold, design: .rounded))
                        .minimumScaleFactor(0.7).lineLimit(2)
                        .multilineTextAlignment(row ? .leading : .center)
                        .frame(maxWidth: .infinity, alignment: row ? .leading : .center)
                    if q.answered {
                        Image(systemName: playing ? "stop.circle.fill" : "play.circle.fill")
                            .font(compact ? .title2 : .title).foregroundStyle(Color.lagoon)
                    }
                }
                .padding(.horizontal, row ? 3 : 6)
                .padding(.trailing, row ? 8 : 0)
                .frame(height: row ? nil : (compact ? 50 : 74))
            }
            .frame(maxWidth: .infinity)
            .padding(5)
            .background(.white, in: RoundedRectangle(cornerRadius: 21))
            .overlay {
                RoundedRectangle(cornerRadius: 21)
                    .strokeBorder(answer ? Color.lagoon : picked ? Color.sunflower : .clear, lineWidth: 4)
            }
            .shadow(color: Color.ink.opacity(0.09), radius: 6, y: 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(CardPress())
        .disabled(!q.heard && !q.answered)
        .accessibilityLabel(option.bird.name)
        .accessibilityValue(answer ? "Correct bird" : picked ? "Your guess" : "")
        .accessibilityHint(q.answered ? "Play or stop this bird’s call" : "Choose this bird")
        .accessibilityIdentifier("quizChoice.\(option.id)")
    }

    @ViewBuilder
    private func footer(_ quizState: SoundQuiz, question q: SoundQuiz.Question, compact: Bool) -> some View {
        let last = quizState.index == quizState.questions.count - 1
        let failed = sound.failed != nil
        if q.answered {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(q.call.bird.name).font(compact ? .headline : .title2.bold())
                        .accessibilityIdentifier("quizAnswer")
                    Text(failed ? "Couldn’t play that sound. Tap to retry." : "Tap any bird to compare calls.")
                        .font(compact ? .subheadline : .body)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Button {
                    sound.stop()
                    activity = Date()
                    quiz?.advance()
                } label: {
                    Label(last ? "Results" : "Next call", systemImage: "arrow.right")
                        .font(.headline).foregroundStyle(.white).fixedSize()
                        .padding(.horizontal, compact ? 14 : 22).frame(height: compact ? 48 : 56)
                        .background(Color.lagoon, in: Capsule())
                }
                .accessibilityIdentifier("quizNext")
            }
        } else {
            HStack {
                Text(failed ? "Can’t play this call. Retry or skip it." : q.heard ? "Tap the bird you heard." : "Listen first, then pick a bird.")
                    .font(compact ? .subheadline.bold() : .headline)
                Spacer(minLength: 6)
                Button {
                    sound.stop()
                    activity = Date()
                    quiz?.skip()
                } label: {
                    Text("Skip").font(.headline).foregroundStyle(Color.lagoon)
                        .frame(minHeight: 46).padding(.horizontal, 18)
                        .background(.white, in: Capsule())
                }
                .accessibilityIdentifier("quizSkip")
            }
        }
    }

    private func results(_ completed: SoundQuiz, compact: Bool) -> some View {
        VStack(spacing: compact ? 12 : 18) {
            Text(completed.score == completed.questions.count ? "Perfect round!" : "Round complete!")
                .font(.system(size: compact ? 32 : 42, weight: .heavy, design: .rounded))
                .accessibilityIdentifier("quizComplete")
            Text("Tap a bird to hear its call again.").font(.headline)
            ForEach(completed.questions, id: \.call.id) { question in
                let call = question.call
                Button { listen(call) } label: {
                    HStack(spacing: 12) {
                        BirdPhoto(bird: call.bird, refreshed: day.updated)
                            .frame(width: compact ? 68 : 94, height: compact ? 62 : 76)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(call.bird.name).font(.headline)
                                .lineLimit(2).minimumScaleFactor(0.8)
                                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                            Label(question.correct ? "Correct" : question.skipped ? "Skipped" : "Practise again",
                                  systemImage: question.correct ? "checkmark.circle.fill" : "arrow.clockwise")
                                .font(.subheadline).foregroundStyle(Color.lagoon)
                        }
                        Spacer()
                        Image(systemName: sound.playing == call.clip.id ? "stop.circle.fill" : "play.circle.fill")
                            .font(.largeTitle).foregroundStyle(Color.lagoon).padding(.trailing, 10)
                    }
                    .padding(6).background(.white, in: RoundedRectangle(cornerRadius: 20))
                }
                .accessibilityIdentifier("quizReview.\(call.id)")
            }
            if sound.failed != nil { Text("Couldn’t play that call. Tap to retry.") }
            if completed.score < completed.questions.count {
                Button {
                    sound.stop()
                    activity = Date()
                    quiz = completed.practice()
                } label: {
                    Label("Practise missed calls", systemImage: "arrow.counterclockwise")
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 52)
                        .background(Color.sunflower, in: Capsule())
                }
                .accessibilityIdentifier("quizPractice")
            }
            Button(action: restart) {
                Label("New round", systemImage: "shuffle")
                    .font(.headline).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Color.lagoon, in: Capsule())
            }
            .accessibilityIdentifier("quizRestart")
            Text("BirdNET can mix up calls, especially when several birds sing together.")
                .font(.footnote).multilineTextAlignment(.center).foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
        .frame(maxWidth: 580)
    }
}

/// A decorative progress meter, deliberately identical for every mystery call.
private struct CallWave: View {
    let progress: Double

    var body: some View {
        Canvas { context, size in
            let peaks: [CGFloat] = [0.15, 0.27, 0.4, 0.23, 0.55, 0.88, 0.49, 0.68, 0.31, 0.21,
                                    0.53, 0.37, 0.74, 0.98, 0.57, 0.36, 0.53, 0.29, 0.19]
            let step = size.width / CGFloat(peaks.count)
            for (i, fraction) in peaks.enumerated() {
                let height = size.height * fraction * 0.88
                let rect = CGRect(x: (CGFloat(i) + 0.2) * step, y: (size.height - height) / 2,
                                  width: step * 0.6, height: height)
                let filled = Double(i) / Double(peaks.count) < progress
                context.fill(Path(roundedRect: rect, cornerRadius: step * 0.3),
                             with: .color(filled ? Color.sunflower : .white.opacity(0.58)))
            }
        }
        .accessibilityHidden(true)
    }
}
