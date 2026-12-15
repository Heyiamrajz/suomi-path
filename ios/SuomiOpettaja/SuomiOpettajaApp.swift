import SwiftUI

@main struct SuomiOpettajaApp: App {
    @StateObject private var store = StudyStore()
    @StateObject private var speech = FinnishSpeech()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(store).environmentObject(speech)
                .tint(Palette.teal)
                .alert("Finnish audio", isPresented: Binding(get: { speech.problem != nil }, set: { if !$0 { speech.problem = nil } })) {
                    Button("OK") { speech.problem = nil }
                } message: { Text(speech.problem ?? "") }
        }
    }
}

enum Palette {
    static let teal = Color(red: 0.02, green: 0.48, blue: 0.47)
    static let ink = Color(red: 0.08, green: 0.23, blue: 0.28)
    static let mist = Color(red: 0.90, green: 0.96, blue: 0.95)
}
struct Panel<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.primary.opacity(0.08)))
    }
}
struct PrimaryButton: View {
    let title: String
    var icon: String = "arrow.right"
    var disabled = false
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack { Spacer(); Text(title).fontWeight(.semibold); Image(systemName: icon); Spacer() }
                .padding(15).foregroundStyle(.white)
                .background(disabled ? Color.gray : Palette.teal, in: RoundedRectangle(cornerRadius: 15))
        }.buttonStyle(.plain).disabled(disabled)
    }
}
struct SpeakerButton: View {
    @EnvironmentObject var speech: FinnishSpeech
    let phrase: String
    var body: some View {
        Button { speech.speak(phrase) } label: { Image(systemName: "speaker.wave.2.fill").font(.title3).padding(10) }
            .buttonStyle(.bordered).accessibilityLabel("Listen to Finnish")
    }
}
struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { CourseView() }.tabItem { Label("Course", systemImage: "book.closed") }
            NavigationStack { PracticeView() }.tabItem { Label("Practice", systemImage: "waveform.path") }
            NavigationStack { PhrasebookView() }.tabItem { Label("Words", systemImage: "text.book.closed") }
            NavigationStack { SettingsView() }.tabItem { Label("Progress", systemImage: "chart.bar.xaxis") }
        }
    }
}
struct CourseView: View {
    @EnvironmentObject var store: StudyStore
    @State private var level = "A0"
    private let levels = ["A0", "A1", "A2", "B1", "B2"]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) { Image("BrandMark").resizable().scaledToFit().frame(width: 40, height: 40).clipShape(RoundedRectangle(cornerRadius: 10)).accessibilityHidden(true); Text("SUOMI OPETTAJA").font(.caption.weight(.bold)).tracking(2) }
                    Text("Suomea joka päivä.").font(.largeTitle.bold())
                    Text("नेपालीमा बुझ्दै, फिनिस सिकौँ।").font(.headline)
                    HStack { Label("\(store.progress.xp) XP", systemImage: "sparkle"); Spacer(); Label("\(store.progress.passed.count)/\(store.chapters.count) chapters", systemImage: "checkmark.seal") }
                        .font(.subheadline.weight(.semibold))
                    ProgressView(value: Double(store.progress.passed.count), total: Double(max(1, store.chapters.count))).tint(.white)
                }.padding(24).foregroundStyle(.white).background(Palette.ink, in: RoundedRectangle(cornerRadius: 26))
                if store.chapters.isEmpty { Text("Course content is missing. Rebuild the app with its curriculum.").foregroundStyle(.red) }
                if let next = store.chapters.first(where: { !store.progress.passed.contains($0.id) }) {
                    NavigationLink { ChapterView(chapter: next) } label: {
                        HStack { VStack(alignment: .leading, spacing: 4) { Text("Continue learning").font(.caption.bold()); Text(next.title).font(.headline) }; Spacer(); Image(systemName: "arrow.forward.circle.fill").font(.title2) }
                            .padding(18).foregroundStyle(Palette.ink).background(Palette.mist, in: RoundedRectangle(cornerRadius: 18))
                    }.buttonStyle(.plain)
                }
                Picker("Level", selection: $level) { ForEach(levels, id: \.self) { Text($0) } }.pickerStyle(.segmented)
                let items = store.chapters.filter { $0.level == level }
                Text("\(level) · \(items.first?.levelNe ?? "")").font(.title2.bold())
                ForEach(Array(items.enumerated()), id: \.element.id) { index, c in
                    NavigationLink { ChapterView(chapter: c) } label: {
                        HStack(spacing: 15) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 15).fill(Palette.teal.opacity(0.13)).frame(width: 54, height: 54)
                                if store.progress.passed.contains(c.id) { Image(systemName: "checkmark.seal.fill").font(.title2).foregroundStyle(Palette.teal) }
                                else { Text(String(format: "%02d", index+1)).font(.title3.bold()).foregroundStyle(Palette.teal) }
                            }
                            VStack(alignment: .leading, spacing: 5) { Text(c.title).font(.headline); Text(c.goal).font(.caption).foregroundStyle(.secondary); Text("Best \(store.progress.best[c.id] ?? 0)/\(c.questions.count)").font(.caption2.weight(.semibold)).foregroundStyle(Palette.teal) }
                            Spacer(); Image(systemName: "chevron.right").foregroundStyle(.secondary)
                        }.padding(14).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
                    }.buttonStyle(.plain)
                }
                Text("Independent study • A0–B2 supplementary course, not an official proficiency assessment.").font(.caption).foregroundStyle(.secondary)
            }.padding()
        }.navigationTitle("Learning path").navigationBarTitleDisplayMode(.inline)
    }
}
struct ChapterView: View {
    @EnvironmentObject var store: StudyStore
    @EnvironmentObject var speech: FinnishSpeech
    let chapter: Chapter
    @State private var draft = ""
    @State private var showModel = false
    @State private var saved = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(chapter.level + " • " + chapter.levelNe).font(.caption.bold()).foregroundStyle(Palette.teal)
                Text(chapter.title).font(.largeTitle.bold())
                Text(chapter.goal).foregroundStyle(.secondary)
                Panel {
                    Label("नियम बुझ्नुहोस् · Learn", systemImage: "lightbulb.fill").font(.headline).foregroundStyle(Palette.teal)
                    Text(chapter.ruleNe).font(.body)
                    Divider(); Text(chapter.rule).font(.subheadline).foregroundStyle(.secondary)
                }
                Panel {
                    Text("Key phrases · शब्द र वाक्य").font(.headline)
                    ForEach(Array(chapter.pairs.enumerated()), id: \.offset) { i, p in
                        HStack {
                            VStack(alignment: .leading, spacing: 5) { Text(p.fi).font(.headline); Text(p.en).font(.subheadline).foregroundStyle(.secondary) }
                            Spacer()
                            Button { store.favourite(chapter.id + ":p:" + String(i)) } label: {
                                Image(systemName: store.progress.favourites.contains(chapter.id + ":p:" + String(i)) ? "bookmark.fill" : "bookmark")
                            }.buttonStyle(.plain).accessibilityLabel("Toggle saved phrase")
                            SpeakerButton(phrase: p.fi)
                        }
                        if i < chapter.pairs.count-1 { Divider() }
                    }
                }
                Panel {
                    Text("Conversation · संवाद").font(.headline)
                    ForEach(Array(chapter.dialogue.enumerated()), id: \.offset) { _, line in
                        VStack(alignment: line.speaker == "A" ? .leading : .trailing, spacing: 6) {
                            Text("Speaker " + line.speaker).font(.caption).foregroundStyle(.secondary)
                            HStack {
                                if line.speaker != "A" { Spacer(minLength: 12) }
                                Text(line.fi).font(.body.weight(.medium)); SpeakerButton(phrase: line.fi)
                                if line.speaker == "A" { Spacer(minLength: 12) }
                            }
                            Text(line.en).font(.caption).foregroundStyle(.secondary)
                        }.padding(12).frame(maxWidth: .infinity, alignment: line.speaker == "A" ? .leading : .trailing)
                            .background(Palette.teal.opacity(line.speaker == "A" ? 0.08 : 0.16), in: RoundedRectangle(cornerRadius: 14))
                    }
                }
                Panel {
                    Text("Try it yourself · आफैँ लेख्नुहोस्").font(.headline)
                    Text(chapter.task)
                    TextEditor(text: $draft).frame(minHeight: 100).padding(5).overlay(RoundedRectangle(cornerRadius: 10).stroke(.secondary.opacity(0.3)))
                        .accessibilityLabel("Your Finnish response")
                    Button(saved ? "Saved locally" : "Save response") { store.draft(chapter.id, draft); saved = true }.buttonStyle(.bordered)
                    DisclosureGroup("Model and self-check", isExpanded: $showModel) {
                        Text(chapter.model).padding(.top, 8)
                        SpeakerButton(phrase: chapter.model)
                        Text("नियम, शब्दक्रम र क्रियाको रूप मिलेको छ कि हेर्नुहोस्। यो अभ्यास आफैँ जाँच्ने हो।").font(.footnote)
                    }
                }
                NavigationLink { QuizView(title: chapter.title, questions: chapter.questions, chapter: chapter) } label: {
                    Label("Start interactive lesson", systemImage: "play.fill").font(.headline).frame(maxWidth: .infinity).padding(15).foregroundStyle(.white).background(Palette.teal, in: RoundedRectangle(cornerRadius: 15))
                }
                NavigationLink { QuizView(title: "Listening · " + chapter.title, questions: chapter.listeningQuestions, chapter: nil) } label: {
                    Label("Listening & dictation", systemImage: "headphones").font(.headline).frame(maxWidth: .infinity).padding(14).background(Palette.teal.opacity(0.12), in: RoundedRectangle(cornerRadius: 15))
                }.simultaneousGesture(TapGesture().onEnded { speech.refresh() }).disabled(speech.voices.isEmpty)
                if speech.voices.isEmpty { Text("फिनिस आवाज उपलब्ध छैन। Progress → Voice मा सेटिङ हेर्नुहोस्।").font(.caption).foregroundStyle(.secondary) }
            }.padding()
        }.navigationTitle("Chapter").navigationBarTitleDisplayMode(.inline)
            .onAppear { draft = store.progress.drafts[chapter.id] ?? ""; speech.refresh() }
            .onChange(of: draft) { _ in saved = false }
    }
}
