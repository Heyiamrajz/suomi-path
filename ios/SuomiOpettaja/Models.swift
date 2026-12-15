import Foundation

struct Phrase: Codable, Hashable { let fi: String; let en: String }
struct DialogueLine: Codable, Hashable { let speaker: String; let fi: String; let en: String }
struct Question: Codable, Identifiable, Hashable {
    let id: String, kind: String, prompt: String, answer: String
    let options: [String]
    let why: String, whyNe: String, audio: String, hint: String
}
struct Chapter: Codable, Identifiable, Hashable {
    let id: String, level: String, levelNe: String, title: String, goal: String
    let rule: String, ruleNe: String
    let pairs: [Phrase]
    let dialogue: [DialogueLine]
    let questions: [Question]
    let task: String, model: String
    var listeningQuestions: [Question] {
        pairs.enumerated().map { index, p in
            Question(id: id + ":listen:" + String(index), kind: "listen", prompt: "Listen and type the Finnish phrase.", answer: p.fi, options: [], why: p.en, whyNe: "सुनेको फिनिस वाक्य सही अक्षर र शब्दक्रममा लेख्नुहोस्। सही रूप: " + p.fi, audio: p.fi, hint: p.en)
        }
    }
}
enum AnswerCheck {
    static func normalize(_ s: String) -> String {
        s.precomposedStringWithCanonicalMapping.lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: ".!?"))
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
    static func correct(_ answer: String, _ target: String) -> Bool { normalize(answer) == normalize(target) }
}
struct ReviewItem: Codable, Equatable { var due: Date; var interval: Int }
struct StudyProgress: Codable {
    var best: [String: Int] = [:]
    var passed: Set<String> = []
    var mistakes: Set<String> = []
    var favourites: Set<String> = []
    var review: [String: ReviewItem] = [:]
    var days: Set<String> = []
    var drafts: [String: String] = [:]
    var answers = 0, correctAnswers = 0
    var xp: Int { best.values.reduce(0, +) * 10 }
    mutating func record(_ question: String, correct: Bool, now: Date = Date()) {
        answers += 1
        if correct { correctAnswers += 1; mistakes.remove(question) } else { mistakes.insert(question) }
        let old = review[question]?.interval ?? 0
        let interval = correct ? max(1, min(30, old * 2)) : 0
        review[question] = ReviewItem(due: now.addingTimeInterval(correct ? Double(interval) * 86400 : 300), interval: interval)
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
        days.insert(f.string(from: now))
    }
    @discardableResult mutating func complete(_ chapter: String, correct: Int, total: Int) -> Int {
        guard total > 0 else { return 0 }
        let score = max(0, min(correct, total)), old = best[chapter] ?? 0
        best[chapter] = max(score, old)
        if Double(score) / Double(total) >= 0.7 { passed.insert(chapter) }
        return max(0, score - old) * 10
    }
    func due(_ date: Date = Date()) -> Set<String> {
        Set(review.filter { $0.value.due <= date }.map(\.key))
    }
}
