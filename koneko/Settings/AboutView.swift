import SwiftUI

/// About Koneko: mascot, version, what the app does, privacy and credits.
struct AboutView: View {
    @State private var showCredits = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image("Mascot")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 160, height: 160)
                    .padding(20)
                    .background(
                        Circle().fill(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.80, blue: 0.47), Color(red: 1.0, green: 0.50, blue: 0.45)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    )

                VStack(spacing: 4) {
                    Text("Koneko")
                        .font(.handwriting(size: 44))
                    Text("こねこ ・ kitten")
                        .font(.handwriting(size: 18))
                        .foregroundStyle(.secondary)
                    Text(AppInfo.versionText)
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
                        .textSelection(.enabled)
                }

                Text("Learn to write Japanese, one little stroke at a time.")
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)

                dedication

                VStack(alignment: .leading, spacing: 12) {
                    feature("mic.fill", "Say or type a word in English or Japanese")
                    feature("character.book.closed", "See it in kanji, hiragana or katakana, with furigana")
                    feature("pencil.tip", "Watch the stroke order, then practise with Apple Pencil")
                    feature("speaker.wave.2.fill", "Hear how it sounds")
                    feature("book.pages", "Read books and manga with explanations of each sentence")
                    feature("book", "Keep your words in folders, on iPad, Mac and Apple Watch")
                }
                .padding()
                .frame(maxWidth: 480, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.orange.opacity(0.08)))

                VStack(alignment: .leading, spacing: 6) {
                    Label("Privacy", systemImage: "hand.raised.fill")
                        .font(.headline)
                    Text("Speech is recognised on the device whenever possible. Printed words in photos are read on the device. Only the words you look up, and the part of a photo you crop to read or check handwriting, are sent to the AI service you choose in Settings (OpenRouter, or Anthropic's Claude API). In Reading, the text you select or type, or the part of a page you crop, is sent, with the text of the parts read before in the same reading. Your word list stays on your devices and in your own iCloud; your readings stay on this device.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: 480, alignment: .leading)

                Button("Credits & licenses", systemImage: "heart.text.square") { showCredits = true }
                    .buttonStyle(.bordered)

                Text("Made with ❤️ for young learners of Japanese\n© \(Calendar.current.component(.year, from: .now).formatted(.number.grouping(.never))) Koneko")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("About")
        .sheet(isPresented: $showCredits) { CreditsView() }
    }

    /// A note from her dad, kept in French.
    private var dedication: some View {
        VStack(alignment: .trailing, spacing: 10) {
            Text(verbatim: "“Chère Nathalie, il faut travailler, sinon par goût, au moins par désespoir, puisque, tout bien vérifié, travailler est moins ennuyeux que s'amuser.”")
                .font(.handwriting(size: 20))
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(verbatim: "Tati")
                .font(.handwriting(size: 22))
                .foregroundStyle(.orange)
        }
        .padding()
        .frame(maxWidth: 480)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.pink.opacity(0.08)))
        .environment(\.locale, Locale(identifier: "fr"))
    }

    private func feature(_ icon: String, _ text: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: icon)
                .foregroundStyle(.orange)
                .frame(width: 26)
        }
    }
}
