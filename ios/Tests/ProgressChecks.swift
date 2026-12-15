import Foundation
@main struct ProgressChecks {
    static func main() throws {
        let url = URL(fileURLWithPath: CommandLine.arguments[1])
        let chapters = try JSONDecoder().decode([Chapter].self, from: Data(contentsOf: url))
        precondition(chapters.count == 25)
        for level in ["A0","A1","A2","B1","B2"] { precondition(chapters.filter { $0.level == level }.count == 5) }
        let questions = chapters.flatMap(\.questions)
        precondition(questions.count == 200 && Set(questions.map(\.id)).count == 200)
        precondition(chapters.flatMap(\.listeningQuestions).count == 100)
        precondition(questions.allSatisfy { !$0.whyNe.isEmpty && !$0.answer.isEmpty })
        precondition(AnswerCheck.correct("  HYVÄÄ   HUOMENTA! ", "Hyvää huomenta."))
        precondition(!AnswerCheck.correct("hyvaa", "hyvää"))
        var state = StudyProgress()
        precondition(state.complete("a", correct: 5, total: 8) == 50 && !state.passed.contains("a"))
        precondition(state.complete("a", correct: 6, total: 8) == 10 && state.passed.contains("a"))
        precondition(state.complete("a", correct: 4, total: 8) == 0 && state.xp == 60)
        precondition(state.complete("a", correct: 8, total: 8) == 20 && state.xp == 80)
        precondition(state.complete("a", correct: 8, total: 8) == 0)
        let now = Date()
        state.record("a:0", correct: false, now: now)
        precondition(state.mistakes.contains("a:0"))
        precondition(state.due(now.addingTimeInterval(301)).contains("a:0"))
        state.record("a:0", correct: true, now: now)
        precondition(!state.mistakes.contains("a:0"))
        precondition(!state.due(now).contains("a:0"))
        let restored = try JSONDecoder().decode(StudyProgress.self, from: JSONEncoder().encode(state))
        precondition(restored.xp == 80 && restored.passed.contains("a"))
        print("PASS: curriculum, Finnish diacritics, personal-best XP, spaced review, progress serialization")
    }
}
