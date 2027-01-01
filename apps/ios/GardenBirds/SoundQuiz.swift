import AVFoundation
import Foundation

/// Keep a small set of playable clips in memory for the lifetime of a round.
/// Replays and comparisons always use the same sound, even if Wi-Fi drops out.
struct QuizCall: Identifiable {
    let bird: Bird
    let clip: Recording
    let audio: Data
    var id: String { bird.id }
}

extension BirdNET {
    enum QuizError: Error { case tooFewCalls }

    func quizCalls(birds: [Bird], day: String) async throws -> [QuizCall] {
        var calls: [QuizCall] = []
        var candidates = Bird.ranked(birds).prefix(15).shuffled()[...]
        // Bound both the number of requests in flight and how far we search on a quiet day.
        while calls.count < 5 && !candidates.isEmpty {
            try Task.checkCancellation()
            let batch = candidates.prefix(5 - calls.count)
            candidates = candidates.dropFirst(batch.count)
            try await withThrowingTaskGroup(of: QuizCall?.self) { group in
                for bird in batch {
                    group.addTask { try await quizCall(for: bird, day: day) }
                }
                for try await result in group {
                    guard let call = result, !calls.contains(where: {
                        $0.clip.id == call.clip.id || $0.bird.name == call.bird.name ||
                        $0.clip.time.prefix(5) == call.clip.time.prefix(5)
                    }) else { continue }
                    calls.append(call)
                }
            }
        }
        guard calls.count >= 2 else { throw QuizError.tooFewCalls }
        return calls
    }

    private func quizCall(for bird: Bird, day: String) async throws -> QuizCall? {
        let clips = try await recordings(for: bird, day: day, forQuiz: true)
        // Include variety among high-confidence clips. Try another if an audio file has expired.
        for clip in clips.prefix(3).shuffled().sorted(by: { $0.verified == "correct" && $1.verified != "correct" }) {
            try Task.checkCancellation()
            do {
                let data = try await audio(clip)
                guard try AVAudioPlayer(data: data).duration > 0 else { continue }
                return QuizCall(bird: bird, clip: clip, audio: data)
            } catch {
                try Task.checkCancellation()
                if let error = error as? URLError, error.code != .badServerResponse { throw error }
            }
        }
        return nil
    }
}

struct SoundQuiz {
    struct Question {
        let call: QuizCall
        let choices: [QuizCall]
        fileprivate(set) var heard = false
        fileprivate(set) var guess: String?
        fileprivate(set) var skipped = false
        var correct: Bool { guess == call.id }
        var answered: Bool { guess != nil || skipped }
    }

    private let pool: [QuizCall]
    private(set) var questions: [Question]
    private(set) var index = 0

    init(calls: [QuizCall]) {
        self.init(pool: calls, targets: calls)
    }

    private init(pool: [QuizCall], targets: [QuizCall]) {
        self.pool = pool
        questions = targets.shuffled().map { target in
            let others = pool.filter { $0.id != target.id }.shuffled().prefix(2)
            return Question(call: target, choices: ([target] + others).shuffled())
        }
    }

    var current: Question? { questions.indices.contains(index) ? questions[index] : nil }
    var score: Int { questions.filter(\.correct).count }

    mutating func markHeard(_ recordingID: Int) {
        guard let current, !current.answered, current.call.clip.id == recordingID else { return }
        questions[index].heard = true
    }

    mutating func guess(_ birdID: String) {
        guard let current, current.heard, !current.answered,
              current.choices.contains(where: { $0.id == birdID }) else { return }
        questions[index].guess = birdID
    }

    mutating func skip() {
        guard let current, !current.answered else { return }
        questions[index].skipped = true
    }

    mutating func advance() {
        guard current?.answered == true else { return }
        index += 1
    }

    func practice() -> SoundQuiz? {
        let missed = questions.filter { !$0.correct }.map(\.call)
        guard current == nil, !missed.isEmpty else { return nil }
        return SoundQuiz(pool: pool, targets: missed)
    }
}
