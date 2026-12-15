import SwiftUI
import AVFoundation

@MainActor final class StudyStore: ObservableObject {
    @Published private(set) var progress: StudyProgress
    @Published var storageError: String?
    let chapters: [Chapter]
    private let defaults: UserDefaults, key = "suomi-opettaja-native-progress-v1"
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: key) {
            do { progress = try JSONDecoder().decode(StudyProgress.self, from: data) }
            catch { progress = StudyProgress(); storageError = "Saved progress could not be decoded. Your previous data is retained until you study again." }
        } else { progress = StudyProgress() }
        if let url = Bundle.main.url(forResource: "curriculum", withExtension: "json"),
           let data = try? Data(contentsOf: url), let rows = try? JSONDecoder().decode([Chapter].self, from: data) {
            chapters = rows
        } else { chapters = [] }
    }
    var allQuestions: [Question] { chapters.flatMap { $0.questions + $0.listeningQuestions } }
    var reviewQuestions: [Question] { allQuestions.filter { progress.due().contains($0.id) || progress.mistakes.contains($0.id) } }
    func record(_ q: Question, correct: Bool) { progress.record(q.id, correct: correct); save() }
    func complete(_ id: String, score: Int, total: Int) -> Int { let gain = progress.complete(id, correct: score, total: total); save(); return gain }
    func favourite(_ key: String) { if progress.favourites.contains(key) { progress.favourites.remove(key) } else { progress.favourites.insert(key) }; save() }
    func draft(_ id: String, _ text: String) { progress.drafts[id] = text; save() }
    private func save() {
        do { let encoded = try JSONEncoder().encode(progress); defaults.set(encoded, forKey: key) }
        catch { storageError = "Unable to save progress." }
    }
}
@MainActor final class FinnishSpeech: ObservableObject {
    @Published var voices: [AVSpeechSynthesisVoice] = []
    @Published var problem: String?
    @Published var chosen = UserDefaults.standard.string(forKey: "finnishVoice") ?? "" { didSet { UserDefaults.standard.set(chosen, forKey: "finnishVoice") } }
    @Published var speed = UserDefaults.standard.object(forKey: "finnishSpeechSpeed") == nil ? 0.46 : UserDefaults.standard.double(forKey: "finnishSpeechSpeed") { didSet { UserDefaults.standard.set(speed, forKey: "finnishSpeechSpeed") } }
    private let synthesizer = AVSpeechSynthesizer()
    init() { refresh() }
    func refresh() {
        voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.lowercased().hasPrefix("fi") }
            .sorted { $0.quality.rawValue > $1.quality.rawValue }
    }
    var voice: AVSpeechSynthesisVoice? { voices.first { $0.identifier == chosen } ?? voices.first }
    func stop() { synthesizer.stopSpeaking(at: .immediate) }
    func speak(_ text: String) {
        refresh()
        guard let voice else {
            problem = "No Finnish voice is available. Install a Finnish voice in iPhone Settings → Accessibility → Spoken Content / Read & Speak → Voices, then try again."
            return
        }
        stop()
        do { try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio); try AVAudioSession.sharedInstance().setActive(true) }
        catch { problem = "Audio could not be started. Please try again."; return }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice; utterance.rate = Float(speed); utterance.pitchMultiplier = 1
        synthesizer.speak(utterance)
    }
}
