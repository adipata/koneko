# Koneko — specification and developer guide

Read this first in a new development session. It describes what the app is, who it's for,
how the code is organised, and the rules that keep it building.

## 1. Product

Koneko (こねこ, "kitten") helps **Nathalie, a 9-year-old English speaker**, learn to write
Japanese. It runs on **iPad, iPhone and Mac**, with a companion **Apple Watch** app.
Her main device is an iPad with an Apple Pencil.

- **Write** (main screen): she says or types a word.
  - Hold-to-talk works in English or 日本語, with a segmented switch. Typing uses a search
    field with an ➜ button.
  - 📷 Words from a photo (iPhone/iPad only, `Photo/`): take or choose a photo. Printed text
    is read on the device with VisionKit Live Text (`ImageAnalyzer`, ja + en) and she selects
    the words; handwriting is cropped (`PhotoCropView`) and only the crop is sent to the AI
    (`HandwritingReader`, image input via `requestJSON(imageJPEG:)`, using
    `AppSettings.imageModel`, which skips models that can't read images). The text then goes
    into the field and is looked up.
  - English is translated by an LLM (through OpenRouter or the Claude API), which returns
    several candidates.
  - Japanese typed directly is shown as is, with no AI call if it's offline.
  - The word card shows:
    - an emoji, the word with furigana (wrapping `FuriganaText`), romaji and meaning
    - Say it, Say it slowly and Copy buttons
    - Pin and Add to folder (`SaveWordBar`)
    - each character's stroke-order animation, and practice by tracing with Apple Pencil,
      a finger or a mouse, with stroke checking and 1–3 stars
- **My words**: every word she looks up is saved automatically.
  - Chips for All words and 📌 Pinned, plus a 📁 Folders drop-down (new, rename, delete).
  - English/Japanese search.
  - Swipe or context menu per word; Select mode for bulk move, pin and delete.
  - Flash cards from one or more folders (or All / Pinned), from search results, or from
    the words ticked in Select mode (`WordFlashPickerView`).
  - In English → 日本語 flash cards (word decks here, and the kana/kanji/set decks in Learn),
    📷 **Check my writing** (iPhone/iPad only), next to the speaker under the card: she writes the word on paper, takes or chooses a photo, frames it, and the AI
    (`HandwritingCoach`, `settings.imageModel`) returns advice shown in a box: what it read,
    whether it's the right word, the word as a whole (missing/wrong characters, small kana,
    ゛゜, long vowels), then each character's form. No stroke-order guesses. Words accept
    hiragana for kanji; Learn cards need exactly that kana or kanji (`isWord`).
  - Export/import as JSON; delete-all is in Settings.
- **Learn**:
  - hiragana and katakana charts (basic, ゛゜, combined), with sound, strokes and practice
  - kanji by school grade (1–6, plus 7 = secondary), grouped and searchable, with an AI
    explanation that is cached
  - each kanji shows "Made of": the parts it is built from (秋 = 禾 grain + 火 fire), each with
    its meaning, radical name (のぎへん) and tappable reading chips. Offline data
    (`koneko/Resources/kanji_parts.json`, `KanjiParts`); the parts are also passed to the AI so
    its memory tip matches the real shape
  - the selected character has a Copy button (`CopyButton`: the icon turns into a ✓ briefly)
  - Flash cards, in two modes (picked at the top of a session, remembered):
    - **🌱 Review** (spaced repetition, FSRS): the cards that are due plus a few new ones
      (Settings → New cards per day, per deck and direction), at most ~20 per session. After
      turning a card over she answers 😺 I knew it (swipe right) or 🌱 Not yet (swipe left); a
      missed card comes back a few cards later. On iPhone/iPad there are no Turn over/Next buttons
      (tap and swipe the card); the Mac shows them. Her **garden** (🌱 sprouts, 🌿 growing,
      🌸 in bloom, from each card's stability) is the visible progress. Ends with "All done for
      today 🎉" and a Keep practising button.
    - **🎲 Free practice**: endless random decks, nothing remembered.
  - Flash-card **sets**, made through a Photos-style Select mode; one set can mix hiragana,
    katakana and kanji (`FlashSet.symbols`, each a `FlashSymbol` with its kind). Old
    single-kind sets (`kind` + `items`) still decode.
- **Reading** (iPhone/iPad only, `Reading/`, tab before Settings): a directory of readings
  (`Reading`: title, 📖 book or 🗯️ manga, entries oldest first), saved in
  `Application Support/readings.json` by `ReadingStore`. Create, rename and delete readings;
  delete single entries.
  - In a reading: 📷 Photo / Choose / Paste (system `UIPasteControl` via `PasteImageControl`, no paste prompt, sized like the other round buttons) opens
    `ReadingScanView`, with a segmented switch: ✂️ Crop the picture (`PhotoCropView`, the crop
    is sent as JPEG, default for manga) or 🔤 Select the text (`LiveTextImage`, only the
    selected text is sent, default for books).
  - ⌨️ Type (`ReadingTextView`): she types or pastes Japanese (a word, a name, a few sentences;
    up to 400 characters) and it is explained the same way (`ReadingExplainer.Input.typed`,
    saved with `ReadingSource.typed`, keyboard icon in the history). Typed text is kept as is.
  - `ReadingExplainer` sends the part plus the last 15 entries' text (and their hidden `scene`)
    as context, and gets back `text`, `scene` (manga crops only: one or two sentences about the
    panel; stored, never shown), `translation`, `kana`, `explanation` (one paragraph on how it's
    built; for a single word, how the word is built), `about` (shown as "About the words":
    real meaning, cultural or historical background and where it's used, always for a single
    word, name or short phrase, otherwise only for notable words; empty in parts saved before it
    existed, decoded with `decodeIfPresent`), `words` and `kanji` (one row per different kanji). The explanation is stored in the entry for review, and is
    **never** sent back as context.
  - Selected text comes from Live Text, which misreads similar kanji; the prompt lets the AI
    correct obvious misreadings in `text` (what is saved) and name each change at the start of
    the explanation.
  - Answers are decoded tolerantly and repaired (`Answer.repaired()`: leaked JSON inside a text
    field, like `KanjiExplanation.repaired()`). An answer with text but no explanation or
    translation, or with kanji of the text missing from `kanji`, is asked once more (naming the
    missing kanji); the better answer is kept. Without an explanation it fails with
    `.badResponse`; it is never saved empty. A saved part has
    "Explain again" (toolbar; a prominent box when the explanation is missing), which re-asks
    with its text, its scene and the parts before it.
  - `ReadingEntryContent` shows it; the texts use `SelectableText` (a non-editable
    `UITextView`) because SwiftUI's `.textSelection` can't select part of a text on iOS. Its
    edit menu adds "Look up in Write" (`AppModel.lookUp`). Each row of Words and Kanji has a
    ⊕ Save to My words button (`HistoryStore.record` with a `WordCandidate` built from the row,
    no emoji; ✓ once saved).
  - The prompt treats her as an adult learner (standard grammar terms, concise) and lists every
    kanji, even common ones.
- **Settings**:
  - AI service (OpenRouter or Claude), its API key (Keychain, one per service) and model
  - writing style: as adults write / kanji up to grade N / all hiragana / all katakana
  - furigana, romaji and romaji-in-lists toggles, auto-speak
  - flash cards: Review mode on/off, new cards per day, reset review progress, and
    "Only English on My words cards" (English → 日本語 word cards hide the reading and romaji
    on the front and show them with the Japanese answer; `FlashCardView.detailWithAnswer`)
  - Apple Watch sync, and export/import of My words
  - About, which contains a personal French note from her father ("Tati"). **Do not
    translate or change it.**
- **Splash**: the kitten mascot under falling sakura, with "こねこ ・ For Nathalie, my
  beloved girl" and 「大好きなナタリーへ」. **Keep this text.**
- **Apple Watch**:
  - My words (folders, pinned, all; dictation search) and a word pager with pronunciation
  - kana list and full-screen characters: Digital Crown for next, swipe to switch script
  - flash cards, including sets, in 🌱 Review (when the phone/iPad has Review mode on) and
    🎲 Free practice. Review uses the progress synced from the phone/iPad; after turning a card
    over she taps 🌱 or 😺 in the bottom bar (the crown doesn't skip cards in Review)
  - words and sets are read-only and come from the phone/iPad through iCloud key-value
    storage; review answers go back the same way (see §4)

Tone: friendly and simple for a child, with emoji where it helps, and never scoring,
punishing or pressuring her. Review's "I knew it / Not yet" is private self-assessment for
scheduling: never show percentages, scores or backlog counts, never use red or ✗ for a miss.
The garden (counts of plants) is the only progress shown.

## 2. Platforms and toolchain

- Xcode 27 (the project is also fine with Xcode 26).
- **Deployment targets:** iOS/iPadOS **26.0**, macOS 26.6, watchOS **26.0**.
  - It must keep running on iOS 26; her iPad is on iOS 26. The dad's devices run iOS/watchOS 27.
  - Guard any iOS 27-only API with `if #available`.
- **Targets:**
  - `koneko` app: iOS, iPadOS, Mac (native), visionOS. Bundle ID `lu.pata.koneko`.
  - `KonekoWatch Watch App`: bundle ID `lu.pata.koneko.watchkitapp`, embedded in the iOS app.
- iCloud key-value store identifier: `$(TeamIdentifierPrefix)lu.pata.koneko`, in both
  entitlements files.
- There are no third-party Swift packages. Keep it that way unless there's a strong reason.

### Build settings you must respect

- `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`: every type is on the main actor unless marked
  otherwise.
  - Pure data types and helpers used from background or `Sendable` contexts must be
    `nonisolated` (for example `HistoryEntry`, `WordFolder`, `DictionaryFile`, `KanjiInfo.clean`).
  - Don't pass main-actor static functions as values, such as `.map(Self.f)`. Wrap them in a
    closure: `.map { Self.f($0) }`.
- `SWIFT_APPROACHABLE_CONCURRENCY` is on.
- `MemberImportVisibility` is on: each file must `import` the module whose members it uses.
  For example, `remove(atOffsets:)` needs `import SwiftUI`.
- The folders are **file-system-synchronized groups**, so dropping a file in a folder adds it
  to the target(s):
  - `koneko/` belongs to the app target only.
  - `Shared/` belongs to **both** the app and watch targets.
  - `KonekoWatch/` belongs to the watch target only. It must never end up in the app target,
    because `.verticalPage` and other watch-only APIs break the Mac build.
  - Do **not** add `#if os(watchOS)` guards to work around membership problems. Fix the
    membership instead.

## 3. Code map

```
koneko/                 app target
  MyApp.swift           @main
  App/                  AppModel (shared state), RootView (TabView .sidebarAdaptable,
                        splash, watch-sync onChange), SplashView (+ AppInfo version text)
  ContentView.swift     Write screen
  Translation/          AIClient (protocol, AIProvider, AIModel, TranslationError),
                        OpenRouterClient (strict json_schema response_format),
                        ClaudeClient (Messages API, output_config.format),
                        TranslationPrompt, Translator (status, cache), WordCardView
  Speech/               SpeechInput / SpeechEngine (SFSpeechRecognizer + AVAudioEngine,
                        recreated per recording, AsyncStream updates), HoldToTalkButton
  Strokes/              StrokeLibrary (koneko/Resources/strokes.json, KanjiVG),
                        StrokeOrderView, TracingView, StrokeMatcher, WordStrokesView
  History/              HistoryStore (My words persistence, folders, bulk ops),
                        HistoryView (My words UI), SaveWordBar (Pin/folder on Write),
                        WordFlashPickerView (word flash cards from several folders)
  Learn/                LearnView, KanaStudyView, KanjiBrowserView, KanjiExplainer,
                        KanjiEmoji, KanjiParts, FlashCardSessionView (+ GardenRow),
                        FlashSetsView, FlashSetStore (+ SymbolSelection), ReviewStore
                        (reviews.json), SelectionCheckmark, StudySplit
  Settings/             AppSettings (UserDefaults), Keychain (with macOS legacy fallback),
                        SettingsView, AboutView, WatchSyncController
  Reading/              ReadingStore (models + readings.json), ReadingExplainer (prompt,
                        context), ReadingsView (directory, ReadingRoute, NewReadingSheet,
                        ReadingDetailView), ReadingScanView, ReadingTextView, ReadingEntryView
                        (+ ReadingEntryContent), SelectableText; UI is iOS only
  Photo/                PhotoTextButton (📷 menu, camera/library), CameraPicker,
                        PhotoTextView (Printed via LiveTextImage / Handwriting via
                        PhotoCropView + HandwritingReader), HandwritingCheckView
                        (+ HandwritingCheckButton) and HandwritingCoach for flash
                        cards; iOS only
  Display/              SearchField (shared field style, resetID trick), Clipboard
  CreditsView.swift     licenses
Shared/                 both targets
  WordCandidate         word model (parts with readings, romaji, emoji, meaning)
  Dictionary            HistoryEntry, WordFolder, DictionaryFile (export format), searched()
  CloudSync             WatchSnapshot (LZFSE-compressed JSON in NSUbiquitousKeyValueStore,
                        key "koneko.watchSnapshot.v1", ≤ 1 MB), WatchReviews, review keys
  FlashCards, FlashSets FlashDeck/FlashCard/FlashShuffler (shuffled deck), FlashMode, FlashSet
  SRS                   FSRS-5 scheduler (default parameters, Again/Good only), ReviewState,
                        GardenStage/Garden, WatchAnswer, apply/garden/introducedToday helpers
  ReviewDealer          one Review session's queue (phone and watch)
  KanaChart, KanjiLibrary, KanjiGroups   kana table, kanji grades/info (Resources/*.json)
  Pronouncer, AudioSessionQueue          TTS (see §5)
  WritingStyle          display transformation + Klee One handwriting font
  FuriganaText, FlowLayout, SVGPath, CharacterStrokes
  Resources/            kanji_grades.json, kanji_info.json, kana_strokes.json
KonekoWatch/            watch target: KonekoWatchApp, WatchStore, WatchWordListView,
                        WatchWordPager, WatchKanaViews (WatchRoute), WatchFlashViews
Tools/                  Python generators (see §6)
docs/AppleWatch.md      watch setup and run instructions
```

## 4. Data and persistence

- **My words** are stored in `Application Support/history.json` as a `DictionaryFile` with
  `folders` and `entries`.
  - Every mutation goes through `HistoryStore.save()`, which also bumps `revision`; the watch
    sync depends on that.
  - `HistoryEntry.id == WordCandidate.id`.
- **Export/import** uses the same `DictionaryFile` JSON. Import merges folders by name and
  words by id, keeping the best stars. Keep the format backwards-compatible by making new
  fields optional or giving them defaults.
- **Flash-card sets** live in `FlashSetStore`, which also has a `revision`.
- **Review progress** lives in `ReviewStore` → `Application Support/reviews.json`, a
  `[String: ReviewState]` keyed by `FlashCard.reviewKey(direction)`, e.g.
  `kana:hiragana:か|japaneseFirst`, `kanji:日|englishFirst`, `word:ねこ|cat|japaneseFirst`
  (words by reading + meaning, which don't change with the writing style). Keep these keys
  stable, or progress is lost. It is per device (not in export/import yet), except that the
  device that syncs to the watch shares it with the watch (below).
  `ReviewStore` and `AppSettings` are in the SwiftUI environment (set in `RootView`), which is
  how `FlashCardSessionView` reads them.
- **Settings** are in `UserDefaults` via `AppSettings`. The API key is **only** in the
  Keychain. Never commit keys.
- **Watch sync:**
  - `RootView` watches a sync key built from the history revision, flash-set revision and
    relevant settings, then calls `WatchSyncController`.
  - `WatchSyncController` writes a `WatchSnapshot` to iCloud KVS.
  - The watch reads it in `WatchStore`.
  - When adding a field to `WatchSnapshot`, make it **optional** so older snapshots still
    decode, and add it to the sync key.
  - **Review on the watch** uses two more KVS keys (compressed JSON, `CloudSync.save/load`):
    - `koneko.watchReviews.v1`: `WatchReviews` (all `ReviewState`s, Review mode, new cards per
      day, `resetAt`), written by `WatchSyncController.updateReviews` from `RootView` a few
      seconds after `ReviewStore.revision` changes (debounced, so not once per card).
    - `koneko.watchAnswers.v1`: `[WatchAnswer]` (key, rating, date) written by the watch.
      The phone/iPad/Mac is the source of truth: on launch, foreground and KVS change it replays
      the answers into `ReviewStore` with `[String: ReviewState].apply` (FSRS at the answer's
      time, skipping answers no newer than the card's `lastReview` or before `resetAt`, so
      replaying twice is harmless) and publishes the new progress. The watch keeps its answers
      in `watchAnswers.json`, shows progress + pending answers (`WatchStore.reviewStates`), and
      drops an answer once the progress it gets back includes it. So the watch reviews offline,
      and answers reach the phone next time Koneko is open there.
    - Only a device with Sync to Apple Watch on publishes progress or collects answers.
    - KVS allows 1 MB in total, shared by the snapshot and these keys.
- Translations and kanji explanations are cached on the device.

## 5. Hard-won lessons (don't regress these)

- **Audio / TTS:**
  - `AVSpeechSynthesizer.write` renders each utterance to a cached `.caf` file, which is played
    with `AVAudioPlayer` after a 0.12 s lead-in. Speaking live clipped the first syllable.
  - All `AVAudioSession` calls run on the serial `AudioSessionQueue`, off the main thread.
    On the main thread they trigger Xcode "Hang Risk" warnings.
  - Speak from the **kana reading**, so kanji are never misread.
- **Speech input:**
  - Recreate `AVAudioEngine` for every recording; a reused engine gives "microphone not found"
    when another app used audio.
  - Use a supported locale, with a server-recognition fallback.
  - Deliver updates through an ordered `AsyncStream`.
  - Surface errors to the user.
- **Keyboard:**
  - No toolbar "Done" button above the keyboard; the user finds it ugly.
  - Dismiss on submit and use `.scrollDismissesKeyboard(.immediately)` so the tab bar
    isn't trapped.
- **Clear button with the Japanese IME:** clearing the binding doesn't clear marked text, so
  `SearchField` recreates the `TextField` by changing `resetID`.
- **Watch navigation:** one `NavigationStack(path:)` with a typed `WatchRoute` and **only
  value-based** `NavigationLink`s. Mixing destination-based and value-based links popped
  pages back to the list.
- **Furigana:** `FuriganaText` wraps with `FlowLayout` at one consistent font size. Per-part
  `minimumScaleFactor` made mixed sizes and "…" truncation.
- **Kanji search:** `applyingTransform` (hiragana/romaji) is slow ICU work. Never run it per
  kanji per keystroke, and never search inside `body`. `KanjiLibrary` builds a search index
  once in the background, and `KanjiBrowserView` searches in a debounced `.task(id:)`.
- **Mac:** use `.formStyle(.grouped)` in Settings. On Mac the Keychain falls back to the
  legacy keychain.
- **Text:** don't concatenate `Text` with `+` (deprecated); use `HStack` or interpolation.
- **Install errors:** if Xcode tries to install from `Debug-watchos/koneko.app` on the iPhone,
  re-select the `koneko` scheme and the iPhone destination, then Clean Build Folder. It's
  not a code issue.
- **Watch not updating:** running the iPhone app from Xcode in debug may not install the new
  watch build, so the watch keeps an old version. Install through TestFlight/App Store (or run
  the watch scheme on the watch) and check the watch really has the new build before debugging.

## 6. Data sources and tools

| Resource | Source | License | Regenerate |
|---|---|---|---|
| `koneko/Resources/strokes.json`, `Shared/Resources/kana_strokes.json` | KanjiVG | CC BY-SA 3.0 | `python3 Tools/build_strokes.py` |
| `Shared/Resources/kanji_grades.json` | KANJIDIC2 via kanji-data | CC BY-SA 4.0 | `python3 Tools/build_kanji_grades.py` |
| `Shared/Resources/kanji_info.json` (meanings, readings, radical) | KANJIDIC2 via kanji-data | CC BY-SA 4.0 | `python3 Tools/build_kanji_info.py` |
| `koneko/Resources/kanji_parts.json` (parts of each kanji, their meanings/readings) | KanjiVG + KANJIDIC2 (+ hand-written radical names in the script) | CC BY-SA 3.0 / 4.0 | `python3 Tools/build_kanji_parts.py` |
| Klee One font | Fontworks | SIL OFL 1.1 | — |
| App icon, mascot | generated | — | `Tools/make_app_icon.py`, `Tools/make_mascot.py` |

Credit any new data in `CreditsView`.

## 7. AI (OpenRouter or Claude API)

- Two services (`AIProvider`): **OpenRouter** (OpenAI-compatible chat completions with
  `response_format` = strict `json_schema`) and the **Claude API** (Anthropic's Messages
  endpoint, `output_config.format` = `json_schema`, `effort: low`). Both implement the
  `AIClient` protocol (`requestJSON<Output>`); prompts and schemas are shared.
- `AppSettings.provider` selects the service; each service remembers its own model
  (`model` for OpenRouter, `claudeModel` for Claude; `currentModel` / `aiModel` give the
  active one). Each service has its own API key in the Keychain (`Keychain.apiKey(for:)`).
  Callers get a client with `AIModel.client()`, which throws `missingAPIKey`.
- The default model is the first entry of `AIProvider.modelOptions` (a Gemini Flash model on
  OpenRouter, Claude Opus 5.5 on Claude). It can be changed in Settings.
- Prompts live in `TranslationPrompt` and `KanjiExplainer`. Results must be child-appropriate,
  with an emoji, kana readings per part, and romaji.
- Kana-only Japanese input must find words usually written with kanji (やまぶどう → 山ぶどう).
  The prompt says so; if the answer is still empty, `AIClient.translate` asks once more with
  `TranslationPrompt.kanaRetryMessage`. `WordCandidate.validated(fallbackReading:)` rebuilds a
  non-kana `reading` from the parts, a kana-only word, or the typed kana, instead of dropping it.
- Models sometimes return valid JSON whose text field swallowed the rest of the answer
  (`... ", "examples": [...]}` inside `explanation`). `KanjiExplanation.repaired()` cuts that
  out and recovers the leaked fields; it runs on every new answer and on the saved cache at launch.
- An explanation with no text (`hasContent == false`) is never saved: it shows the "muddled
  answer" error with Try again, and empty ones already in the cache are dropped at launch. The
  card is never blank: without an answer, error or loading state it offers "Get an explanation".
- **Errors:** each client maps HTTP status codes and `URLError`s to `TranslationError`
  (`ClaudeClient` also maps `stop_reason: "refusal"` to `.refused`). `AIProblem(error,
  provider:)` turns each one into a clear title, message and fixes (Try again, Settings, a
  link to the service's website), and `AIProblemView` shows it. Add new failure cases there
  rather than showing a raw `localizedDescription`.
- Only the looked-up words, and the cropped part of a photo for reading or checking handwriting, are sent. The
  privacy text in `AboutView` says so; keep it true. Printed text in photos never leaves the device, except
  in Reading, where the text she selects or types (and the earlier texts of that reading) is sent.
- `requestJSON(maxTokens:)` raises the answer length for long answers (Reading uses 5000; OpenRouter's
  default is 2000, Claude's 16000).

## 8. Working conventions

- **Environment:** development happens in cloud sessions **without Xcode**. You cannot compile.
  - Write code carefully against the build settings above.
  - Push, and let the user build. They report errors and warnings back; fix them precisely
    and minimally.
- **Git:** push to the branch given by the session. Don't open PRs unless asked.
- **Style:** match the surrounding code:
  - short `///` doc comments on types and non-obvious members
  - small private helper views
  - SwiftUI only, `@Observable` models
  - no Combine unless needed
- **Layouts:** check iPhone (compact), iPad (sidebar, `StudySplit` side-by-side) and Mac.
  The watch has its own views.
- **README:** update `README.md` (feature status) when adding a user-visible feature, and this
  file when architecture or rules change.
