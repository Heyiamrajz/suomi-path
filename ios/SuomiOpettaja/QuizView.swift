import SwiftUI

struct QuizView: View {
    @EnvironmentObject var store: StudyStore
    @EnvironmentObject var speech: FinnishSpeech
    @Environment(\.dismiss) private var dismiss
    let title: String, questions: [Question], chapter: Chapter?
    @State private var index = 0
    @State private var score = 0
    @State private var gain = 0
    @State private var answer = ""
    @State private var choices: [String] = []
    @State private var words: [String] = []
    @State private var picked: [Int] = []
    @State private var answerCorrect: Bool? = nil
    @State private var finished = false
    @State private var confirmingExit = false
    @FocusState private var inputFocused: Bool
    var current: Question? { index < questions.count ? questions[index] : nil }
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if finished {
                        result
                    } else if let q = current {
                        HStack {
                            Text("\(index+1) / \(questions.count)").font(.headline)
                            Spacer()
                            Label("\(score) correct", systemImage: "checkmark.circle").font(.subheadline)
                        }
                        ProgressView(value: Double(index), total: Double(max(1, questions.count))).tint(Palette.teal)
                        Text(kindLabel(q.kind)).font(.caption.bold()).foregroundStyle(Palette.teal)
                        Text(q.prompt).font(.title2.bold()).fixedSize(horizontal: false, vertical: true)
                        Text(instruction(q.kind)).font(.subheadline).foregroundStyle(.secondary)
                        if !q.audio.isEmpty { SpeakerButton(phrase: q.audio) }
                        if q.kind == "choice" {
                            ForEach(choices, id: \.self) { choice in
                                Button {
                                    answer = choice
                                } label: {
                                    HStack {
                                        Text(choice).multilineTextAlignment(.leading)
                                        Spacer()
                                        Image(systemName: answer == choice ? "largecircle.fill.circle" : "circle")
                                    }.padding(16).frame(maxWidth: .infinity, alignment: .leading)
                                        .foregroundStyle(answer == choice ? Palette.teal : .primary)
                                        .background(answer == choice ? Palette.teal.opacity(0.10) : Color.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 15))
                                        .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(answer == choice ? Palette.teal : Color.secondary.opacity(0.15), lineWidth: answer == choice ? 2 : 1))
                                }.buttonStyle(.plain).disabled(answerCorrect != nil)
                            }
                        } else if q.kind == "order" {
                            Panel {
                                Text(picked.isEmpty ? "Tap words to build your sentence" : picked.map { words[$0] }.joined(separator: " "))
                                    .font(.title3).frame(minHeight: 55, alignment: .leading)
                                Button("Undo / हटाउनुहोस्") {
                                    if !picked.isEmpty { picked.removeLast(); updateOrder() }
                                }.disabled(picked.isEmpty || answerCorrect != nil)
                            }
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                                ForEach(words.indices, id: \.self) { i in
                                    Button { picked.append(i); updateOrder() } label: {
                                        Text(words[i]).font(.body.weight(.medium)).frame(maxWidth: .infinity).padding(.vertical, 11)
                                            .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                                    }.buttonStyle(.plain).opacity(picked.contains(i) ? 0.3 : 1).disabled(picked.contains(i) || answerCorrect != nil)
                                }
                            }
                        } else {
                            TextField("Kirjoita suomeksi…", text: $answer, axis: .vertical)
                                .padding(16).background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                                .textInputAutocapitalization(.never).autocorrectionDisabled().focused($inputFocused)
                                .disabled(answerCorrect != nil).accessibilityLabel("Type Finnish answer")
                        }
                        if !q.hint.isEmpty { DisclosureGroup("Hint · सङ्केत") { Text(q.hint).font(.subheadline) }.foregroundStyle(.secondary) }
                        if let ok = answerCorrect {
                            Panel {
                                Label(ok ? "सही! · Correct" : "अझ अभ्यास गरौँ · Not quite", systemImage: ok ? "checkmark.circle.fill" : "info.circle.fill")
                                    .font(.headline).foregroundStyle(ok ? Palette.teal : .orange)
                                Text(q.answer).font(.title3.bold())
                                Text(q.whyNe).font(.body)
                                if let c = chapter ?? store.chapters.first(where: { q.id.hasPrefix($0.id + ":") }) { Divider(); Text("व्याकरणको नियम").font(.caption.bold()); Text(c.ruleNe).font(.subheadline) }
                                Text(q.why).font(.footnote).foregroundStyle(.secondary)
                                if q.kind != "choice" || !q.audio.isEmpty { SpeakerButton(phrase: q.audio.isEmpty ? q.answer : q.audio) }
                            }.id("feedback")
                            PrimaryButton(title: index == questions.count-1 ? "See result" : "Continue") { advance() }
                        } else {
                            if q.kind == "listen" && speech.voices.isEmpty {
                                Text("Finnish audio unavailable. You can leave this practice without losing your progress.").font(.subheadline)
                            }
                            PrimaryButton(title: "Check answer · जाँच गर्नुहोस्", icon: "checkmark", disabled: answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) { check(q) }
                        }
                    } else { Text("No questions available.") }
                }.padding().id("top")
            }.onChange(of: answerCorrect) { value in if value != nil { withAnimation { proxy.scrollTo("feedback", anchor: .center) } } }
             .onChange(of: index) { _ in withAnimation { proxy.scrollTo("top", anchor: .top) } }
        }
        .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(!finished)
        .toolbar { if !finished { ToolbarItem(placement: .cancellationAction) { Button("Exit") { confirmingExit = true } } } }
        .confirmationDialog("Leave this exercise?", isPresented: $confirmingExit) {
            Button("Leave", role: .destructive) { dismiss() }
            Button("Keep studying", role: .cancel) {}
        } message: { Text("Answered questions are saved for review. XP is awarded after completing a scored chapter.") }
        .onAppear { if index == 0 && choices.isEmpty && words.isEmpty && answerCorrect == nil { prepare() } }
        .onDisappear { speech.stop() }
    }
    private func kindLabel(_ k: String) -> String {
        switch k { case "choice": return "SELECT • बहुविकल्प"; case "order": return "WORD ORDER • शब्दक्रम"; case "listen": return "DICTATION • सुनेर लेख्नुहोस्"; default: return "WRITE • लेख्नुहोस्" }
    }
    private func instruction(_ k: String) -> String {
        switch k { case "choice": return "अर्थ वा व्याकरणअनुसार सही उत्तर छान्नुहोस्।"; case "order": return "शब्दहरू थिचेर सही क्रम मिलाउनुहोस्।"; case "listen": return "आवाज सुन्नुहोस् र फिनिसमा लेख्नुहोस्।"; default: return "आफ्नो किबोर्डबाट फिनिस उत्तर लेख्नुहोस्।" }
    }
    private func prepare() {
        answer = ""; picked = []; answerCorrect = nil; words = []; choices = []
        guard let q = current else { return }
        choices = Array(Set([q.answer] + q.options)).shuffled()
        words = q.answer.split(whereSeparator: \.isWhitespace).map(String.init).shuffled()
        if q.kind == "listen" { speech.speak(q.audio) }
    }
    private func updateOrder() { answer = picked.map { words[$0] }.joined(separator: " ") }
    private func check(_ q: Question) {
        guard answerCorrect == nil else { return }
        inputFocused = false
        let ok = AnswerCheck.correct(answer, q.answer)
        if ok { score += 1 }
        answerCorrect = ok; store.record(q, correct: ok)
        // Save the final chapter completion immediately when the last answer is checked.
        if index == questions.count-1, let chapter { gain = store.complete(chapter.id, score: score, total: questions.count) }
    }
    private func advance() {
        guard answerCorrect != nil else { return }
        if index == questions.count-1 { finished = true; return }
        index += 1; prepare()
    }
    private var result: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.seal.fill").font(.system(size: 66)).foregroundStyle(Palette.teal)
            Text("अभ्यास सकियो!").font(.largeTitle.bold())
            Text("Session complete").font(.title2)
            Text("\(score) / \(questions.count)").font(.system(size: 48, weight: .heavy, design: .rounded)).monospacedDigit()
            if chapter != nil { Text("+\(gain) XP · Personal best").font(.headline); Text(Double(score)/Double(max(1,questions.count)) >= 0.7 ? "यो अध्याय पास भयो।" : "नियम फेरि पढेर प्रयास गर्नुहोस्।") }
            else { Text("Review practice · no additional XP").foregroundStyle(.secondary) }
            PrimaryButton(title: "Return", icon: "checkmark") { dismiss() }
            Button("Try again · फेरि प्रयास") { index = 0; score = 0; gain = 0; finished = false; prepare() }.buttonStyle(.bordered)
        }.frame(maxWidth: .infinity).padding(.vertical, 25)
    }
}
