import XCTest
@testable import GardenBirds

final class SoundQuizTests: XCTestCase {
    private func call(_ number: Int) -> QuizCall {
        let bird = Bird(scientificName: "Bird \(number)", commonName: "Visitor \(number)", count: 3)
        let clip = Recording(id: number, date: "2027-01-01", time: "10:0\(number):20",
                             scientificName: bird.id, verified: nil, clipName: nil, hasAudio: true)
        return QuizCall(bird: bird, clip: clip, audio: Data([UInt8(number)]))
    }

    func testRecordingQualityFilterOnlyAffectsQuiz() {
        let bird = call(1).bird
        func record(_ id: Int, _ confidence: Double?, _ verified: String? = nil) -> Recording {
            Recording(id: id, date: "2027-01-01", time: "10:0\(id):20", scientificName: bird.id,
                      verified: verified, clipName: nil, hasAudio: true, confidence: confidence)
        }
        let options = [record(1, 0.45, "correct"), record(2, 0.99), record(3, 0.9),
                       record(4, nil), record(5, 0.89), record(6, 1, "false_positive")]
        let day = options[0].date
        XCTAssertEqual(Recording.choices(options, bird: bird, day: day, forQuiz: true).map(\.id), [1, 2, 3])
        XCTAssertEqual(Recording.choices(options, bird: bird, day: day).map(\.id), [5, 4, 3, 2, 1])
    }

    func testListenBeforeGuessingAndScoreOnlyOnce() throws {
        let calls = (1...5).map(call)
        var quiz = SoundQuiz(calls: calls)
        XCTAssertEqual(Set(quiz.questions.map { $0.call.id }), Set(calls.map(\.id)))
        for _ in calls {
            let q = try XCTUnwrap(quiz.current)
            XCTAssertEqual(Set(q.choices.map(\.id)).count, 3)
            XCTAssertTrue(q.choices.contains { $0.id == q.call.id })
            quiz.markHeard(-1)
            quiz.guess(q.call.id)
            quiz.advance()
            XCTAssertEqual(quiz.current?.call.id, q.call.id)
            XCTAssertFalse(try XCTUnwrap(quiz.current).answered)
            quiz.markHeard(q.call.clip.id)
            quiz.guess("not a choice")
            quiz.guess(q.call.id)
            quiz.guess(try XCTUnwrap(q.choices.first { $0.id != q.call.id }).id)
            quiz.skip()
            XCTAssertTrue(try XCTUnwrap(quiz.current).correct)
            quiz.advance()
        }
        XCTAssertNil(quiz.current)
        XCTAssertNil(quiz.practice())
        XCTAssertEqual(quiz.score, 5)
    }

    func testPractiseMissedAndSkippedCallsWithOriginalDistractors() throws {
        let calls = (1...3).map(call)
        var quiz = SoundQuiz(calls: calls)
        let q = try XCTUnwrap(quiz.current)
        quiz.markHeard(q.call.clip.id)
        quiz.guess(try XCTUnwrap(q.choices.first { $0.id != q.call.id }).id)
        quiz.advance()
        let skipped = try XCTUnwrap(quiz.current)
        quiz.skip()
        quiz.advance()
        let last = try XCTUnwrap(quiz.current)
        quiz.markHeard(last.call.clip.id)
        quiz.guess(last.call.id)
        quiz.advance()
        XCTAssertEqual(quiz.score, 1)
        let review = try XCTUnwrap(quiz.practice())
        XCTAssertEqual(Set(review.questions.map { $0.call.id }), [q.call.id, skipped.call.id])
        XCTAssertTrue(review.questions.allSatisfy { !$0.heard && !$0.answered && $0.choices.count == 3 })
        XCTAssertEqual(SoundQuiz(calls: Array(calls.prefix(2))).current?.choices.count, 2)
    }
}
