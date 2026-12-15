import SwiftUI

struct PracticeView: View {
    @EnvironmentObject var store: StudyStore
    @EnvironmentObject var speech: FinnishSpeech
    @State private var level = "A2"
    @State private var selected: [Question] = []
    @State private var title = "Practice"
    @State private var showQuiz = false
    private var levelChapters: [Chapter] { store.chapters.filter { $0.level == level } }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("अभ्यास र दोहोर्‍याइ").font(.largeTitle.bold())
                Text("Build confidence with focused sessions. Practice doesn't inflate XP.").foregroundStyle(.secondary)
                Panel {
                    Label("Smart review", systemImage: "calendar.badge.clock").font(.title2.bold())
                    Text("\(store.reviewQuestions.count) questions to review.").foregroundStyle(.secondary)
                    Text("गल्ती भएका र दोहोर्‍याउने समय पुगेका प्रश्नहरू।").font(.subheadline)
                    PrimaryButton(title: "Review now", icon: "arrow.clockwise", disabled: safe(store.reviewQuestions).isEmpty) { launch(safe(store.reviewQuestions), "Smart review") }
                }
                Panel {
                    Text("Choose your focus").font(.headline)
                    Picker("Level", selection: $level) { ForEach(["A0","A1","A2","B1","B2"], id: \.self) { Text($0) } }.pickerStyle(.segmented)
                    let pool = levelChapters.flatMap(\.questions)
                    PrimaryButton(title: "Mixed practice", icon: "shuffle", disabled: pool.isEmpty) { launch(pool, "Mixed " + level) }
                    PrimaryButton(title: "Grammar drill", icon: "text.magnifyingglass", disabled: pool.isEmpty) { launch(pool.filter { $0.id.hasSuffix(":0") || $0.id.hasSuffix(":1") }, "Grammar " + level) }
                    PrimaryButton(title: "Word order", icon: "rectangle.3.group", disabled: pool.isEmpty) { launch(pool.filter { $0.kind == "order" }, "Word order " + level) }
                    PrimaryButton(title: "Listening", icon: "headphones", disabled: speech.voices.isEmpty || levelChapters.isEmpty) { launch(levelChapters.flatMap(\.listeningQuestions), "Listening " + level) }
                    if speech.voices.isEmpty { Text("Finnish voice unavailable. Open Progress → Voice.").font(.caption).foregroundStyle(.secondary) }
                }
                Panel {
                    Text("Grammar reference · व्याकरण").font(.headline)
                    ForEach(levelChapters) { c in DisclosureGroup(c.title) { VStack(alignment: .leading, spacing: 8) { Text(c.ruleNe); Text(c.rule).font(.subheadline).foregroundStyle(.secondary) }.padding(.top, 8) } }
                }
            }.padding()
        }.navigationTitle("Practice").navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: $showQuiz) { QuizView(title: title, questions: selected, chapter: nil) }
            .onAppear { speech.refresh() }
    }
    private func safe(_ q: [Question]) -> [Question] { q.filter { $0.kind != "listen" || !speech.voices.isEmpty } }
    private func launch(_ pool: [Question], _ label: String) { selected = Array(safe(pool).shuffled().prefix(12)); title = label; showQuiz = !selected.isEmpty }
}
struct PhrasebookView: View {
    @EnvironmentObject var store: StudyStore
    @State private var search = ""
    @State private var onlySaved = false
    struct Entry: Identifiable {
        let id: String, phrase: Phrase, level: String
    }
    var entries: [Entry] {
        store.chapters.flatMap { c in c.pairs.enumerated().map { Entry(id: c.id + ":p:" + String($0.offset), phrase: $0.element, level: c.level) } }
            .filter { e in (!onlySaved || store.progress.favourites.contains(e.id)) && (search.isEmpty || e.phrase.fi.localizedCaseInsensitiveContains(search) || e.phrase.en.localizedCaseInsensitiveContains(search)) }
    }
    var body: some View {
        List {
            Toggle("Saved phrases only", isOn: $onlySaved)
            if entries.isEmpty { Text("No matching phrases.").foregroundStyle(.secondary) }
            ForEach(entries) { e in
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(e.level).font(.caption.bold()).foregroundStyle(Palette.teal)
                        Text(e.phrase.fi).font(.headline)
                        Text(e.phrase.en).font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { store.favourite(e.id) } label: { Image(systemName: store.progress.favourites.contains(e.id) ? "bookmark.fill" : "bookmark") }.buttonStyle(.borderless)
                    SpeakerButton(phrase: e.phrase.fi).buttonStyle(.borderless)
                }
            }
        }.searchable(text: $search, prompt: "Search Finnish or English").navigationTitle("Phrasebook")
    }
}
struct SettingsView: View {
    @EnvironmentObject var store: StudyStore
    @EnvironmentObject var speech: FinnishSpeech
    var body: some View {
        Form {
            Section("Learning progress · प्रगति") {
                LabeledContent("Personal-best XP", value: String(store.progress.xp))
                LabeledContent("Passed chapters", value: "\(store.progress.passed.count)/\(store.chapters.count)")
                LabeledContent("Study days", value: String(store.progress.days.count))
                LabeledContent("Answer accuracy", value: store.progress.answers == 0 ? "—" : "\(100 * store.progress.correctAnswers / max(1,store.progress.answers))%")
                LabeledContent("Mistakes to revisit", value: String(store.progress.mistakes.count))
                if let error = store.storageError { Text(error).foregroundStyle(.red) }
            }
            Section("Finnish voice · उच्चारण") {
                if speech.voices.isEmpty { Text("No Finnish system voice detected. Open Settings → Accessibility → Spoken Content / Read & Speak → Voices, download a Finnish voice, then return.").font(.footnote) }
                Picker("Voice", selection: $speech.chosen) {
                    Text("Best available").tag("")
                    ForEach(speech.voices, id: \.identifier) { voice in Text(voice.name).tag(voice.identifier) }
                }
                VStack(alignment: .leading) {
                    Text("Speech speed")
                    Slider(value: $speech.speed, in: 0.30...0.56, step: 0.02)
                    HStack { Text("Slow"); Spacer(); Text("Natural") }.font(.caption).foregroundStyle(.secondary)
                }
                Button("Refresh Finnish voices") { speech.refresh() }
                Button("Test Finnish pronunciation") { speech.speak("Hyvää huomenta! Tänään harjoittelemme suomen kieltä.") }
                Text("The actual voice quality depends on installed iOS voices. Listening uses native device speech synthesis.").font(.footnote)
            }
            Section("Privacy & offline") {
                Text("No login, no AI service, no tracking. Progress is stored on this device. Uninstalling the app may remove your data; this version does not sync with the website.").font(.subheadline)
                Text("नेपाली व्याख्या सधैँ उपलब्ध छ। आफ्नै गतिमा अभ्यास गर्नुहोस्।").font(.subheadline)
            }
        }.navigationTitle("Progress & settings").onAppear { speech.refresh() }
    }
}
