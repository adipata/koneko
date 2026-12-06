#if os(iOS)
import SwiftUI

/// Japanese text she types or pastes (a word, a name, a sentence from somewhere else), explained
/// like a scanned part and saved in the reading's history.
struct ReadingTextView: View {
    let readingID: Reading.ID
    let store: ReadingStore
    let history: HistoryStore
    let model: AIModel
    let openSettings: () -> Void
    var onLookUp: ((String) -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var focused: Bool
    @State private var explaining: Task<Void, Never>?
    @State private var problem: AIProblem?
    /// The part just explained, shown instead of the text field.
    @State private var result: ReadingEntry?

    /// Longer texts get shallow explanations; a few sentences at a time works best.
    private static let maxLength = 400

    var body: some View {
        NavigationStack {
            Group {
                if let result {
                    resultView(result)
                } else {
                    editor
                }
            }
            .navigationTitle(result == nil ? "Type or paste" : "Explanation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if result == nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            explaining?.cancel()
                            dismiss()
                        }
                    }
                } else {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
            }
        }
    }

    private var trimmed: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var editor: some View {
        VStack(spacing: 16) {
            ZStack(alignment: .topLeading) {
                TextEditor(text: $text)
                    .font(.title3)
                    .focused($focused)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .disabled(explaining != nil)
                if text.isEmpty {
                    Text("A word, a name or a few sentences in Japanese, e.g. 按針")
                        .font(.title3)
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 16)
                        .allowsHitTesting(false)
                }
            }
            .frame(maxWidth: 640, minHeight: 140, maxHeight: 260)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.orange.opacity(0.08)))

            if trimmed.count > Self.maxLength {
                Text("That's a lot of text. Explanations are better a few sentences at a time.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 10) {
                if explaining != nil {
                    ProgressView("Explaining…")
                } else if let problem {
                    AIProblemView(problem: problem, retry: explain) {
                        dismiss()
                        openSettings()
                    }
                } else {
                    Button(action: explain) {
                        Label("Explain it", systemImage: "sparkles")
                            .frame(maxWidth: 360)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(trimmed.isEmpty || trimmed.count > Self.maxLength)
                }
            }
            .frame(minHeight: 90)

            Spacer(minLength: 0)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .onAppear { focused = true }
        .onChange(of: text) { problem = nil }
    }

    private func explain() {
        guard explaining == nil, !trimmed.isEmpty, let reading = store.reading(readingID) else { return }
        let input = ReadingExplainer.Input.typed(trimmed)
        focused = false
        problem = nil
        explaining = Task {
            defer { explaining = nil }
            do {
                let entry = try await ReadingExplainer.explain(input, in: reading, model: model)
                store.add(entry, to: readingID)
                result = entry
            } catch is CancellationError {
                return
            } catch ReadingExplainerError.nothingToRead {
                problem = AIProblem(
                    title: "I couldn't find Japanese text",
                    message: "Type or paste some Japanese to explain.",
                    systemImage: "character.textbox", canRetry: false
                )
            } catch {
                problem = AIProblem(error, provider: model.provider)
            }
        }
    }

    /// Closes the sheet, then looks the words up in Write.
    private func lookUpAndClose(_ text: String) {
        dismiss()
        onLookUp?(text)
    }

    private func resultView(_ entry: ReadingEntry) -> some View {
        let lookUp: ((String) -> Void)? = onLookUp == nil ? nil : { text in lookUpAndClose(text) }
        return ScrollView {
            VStack(spacing: 20) {
                ReadingEntryContent(entry: entry, history: history, onLookUp: lookUp)
                Button("Explain more text", systemImage: "keyboard") {
                    text = ""
                    result = nil
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                Text("Saved in this reading's history.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
    }
}
#endif
