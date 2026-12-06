# Koneko 🐱

An iPad/iPhone app that helps a young learner write Japanese: look up a word, then watch
each character being written stroke by stroke.

## Status

- **Phase 1 (done):** tap a character and watch an animated stroke-order diagram with stroke
  numbers, play/pause, step, replay and speed control.
- **Phase 2 (done):** type a word in English (or Japanese/romaji); an LLM via
  [OpenRouter](https://openrouter.ai) or Anthropic's [Claude API](https://platform.claude.com)
  suggests Japanese words with emoji, furigana, romaji and meaning. Results are cached on the device. Japanese typed directly skips the LLM.
- **Phase 3 (done):** hold-to-talk speech input (on-device where supported) with live
  transcript and "Or did you say…" alternatives.
- **Words from a photo (iPhone/iPad):** the 📷 button on Write takes or picks a photo.
  🔤 Printed: Live Text reads it on the device and she selects the words to use (nothing is
  sent). ✍️ Handwriting: she crops the photo and only the cropped part goes to the AI, which
  returns the text. The text is then looked up as if typed.
- **Pronunciation:** the word is spoken with the best installed Japanese voice (from its kana
  reading, so kanji are never misread); slow mode; tapping a character says its sound.
- **Phase 4 (done):** Practice mode: write each character with Apple Pencil, finger or mouse;
  every stroke is checked for order, direction and shape, with a demo of the right stroke
  after a mistake, an optional guide, and stars at the end.
- **Phase 5 (done):** writing styles (as adults write / only kanji up to her school grade,
  with the rest in hiragana / all hiragana / all katakana), furigana toggle, "My words" history
  with stars earned in Practice, handwriting-style font (Klee One).
- **Apple Watch (in progress):** My words sync through iCloud key-value storage to a
  watchOS app (`KonekoWatch/`, shared code in `Shared/`). Setup: see `docs/AppleWatch.md`.
- **Learn:** hiragana and katakana charts (basic, ゛゜, combined sounds) and kanji by school
  grade with search; each character shows its sound, stroke order and practice, with a Copy button; kanji get an
  AI explanation with example words (cached) and the parts they are made of (e.g. 秋 = 禾 grain + 火 fire)
  with their meanings and readings (`koneko/Resources/kanji_parts.json`, `python3 Tools/build_kanji_parts.py`). Offline kanji data: `Shared/Resources/kanji_info.json`
  (`python3 Tools/build_kanji_info.py`).
- **Reading (iPhone/iPad):** a directory of readings (one per book or manga; create, rename,
  delete). In a reading she takes a photo, chooses one (e.g. a screenshot) or pastes a picture,
  then either 🔤 selects the text (Live Text, only the text is sent) or ✂️ crops a part (e.g.
  one manga panel; the picture is sent). She can also ⌨️ type or paste Japanese text. The AI returns the text (selectable, to copy parts of
  it) and an explanation: English meaning, the text in kana, "About the words" (background,
  cultural or historical context and where it's used, always for a single word or name), how the
  sentence is built, the words and every kanji. Each part is kept in the reading's history; the earlier texts (and, for
  manga panels, a hidden one-line scene description) are sent as context, the explanations are
  not. Selected words can be looked up in Write from the text's edit menu, and each word or
  kanji of the explanation can be saved to My words (⊕).
- **Navigation:** Write · My words · Learn · Reading · Settings as a tab bar on iPhone and a sidebar on
  iPad/Mac (`TabView` with `.sidebarAdaptable`).
- **Watch kana:** Learn → Hiragana/Katakana on the watch: pick a sound from the list, then a
  full-screen character drawn from its strokes (tap to replay the stroke order); Digital Crown
  for the next sound, swipe left/right to switch hiragana ⇄ katakana. Uses the small
  `Shared/Resources/kana_strokes.json`.
- **Flash cards:** Learn → Flash cards (iPhone/iPad/Mac) and Learn → 🃏 Flash cards (watch):
  endless random cards for hiragana, katakana or the kanji of a grade, 日本語 → English or
  English → 日本語; tap to flip, Next / swipe / Digital Crown for another. No scores.
  **Review (spaced repetition, iPhone/iPad/Mac and watch):** pick 🌱 Review at the top of a session to
  get the cards that are due plus a few new ones (FSRS scheduling); answer 😺 I knew it or
  🌱 Not yet after turning a card over, and watch the garden grow (🌱 → 🌿 → 🌸). 🎲 Free
  practice keeps the endless random cards. Settings → Flash cards: on/off, new cards per day,
  reset. On the watch, pick Mode → 🌱 Review in the flash-card menu: it uses the progress
  synced from the phone/iPad (until that arrives, the menu says what to turn on), works offline, and its answers are added to the phone/iPad's
  progress next time Koneko is open there.
  **Sets:** Learn → Select (Photos-style ticks; tap a row/column letter or "Select all" for a
  group; for kanji, search results, a category or a whole grade) → Save as set. One set can mix
  hiragana, katakana and kanji (switch charts while selecting). Sets can be started, edited,
  renamed and deleted from Flash cards, and sync to the watch.
  **Word flash cards:** My words → Flash cards → tick one or more folders (or All words /
  Pinned) → Start; or Select words (across folders) → Actions → Flash cards.
- **Splash & About:** animated launch splash with the kitten mascot and sakura petals (tap to
  skip; respects Reduce Motion); Settings → About Koneko with version, features and privacy.
  Mascot drawn by `Tools/make_mascot.py`.
- **My words:** pin words, sort them into folders, delete single words; export/import the
  whole list (words, folders, pins, stars) as JSON from Settings.

## Setup

Open Settings (gear icon) in the app, choose the AI service (OpenRouter or Claude) and paste
its API key. Keys are stored in the Keychain, one per service. The model can be changed there
too (defaults: `google/gemini-3.7-flash` on OpenRouter, `claude-opus-5-5` on Claude).

## Data and fonts

- `Shared/Resources/kanji_grades.json`: school grade of each jōyō kanji, from KANJIDIC2
  (© EDRDG, CC BY-SA 4.0) via [kanji-data](https://github.com/davidluzgouveia/kanji-data).
  Regenerate with `python3 Tools/build_kanji_grades.py`.
- `koneko/Resources/Fonts/KleeOne-SemiBold.ttf`: [Klee One](https://github.com/fontworks-fonts/Klee)
  by Fontworks, SIL Open Font License 1.1 (license text next to the font).

## Stroke data

`koneko/Resources/strokes.json` is generated from [KanjiVG](https://kanjivg.tagaini.net)
(© Ulrich Apel, [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/)) and is
distributed under the same license. To regenerate it:

```sh
python3 Tools/build_strokes.py            # downloads the pinned KanjiVG release
python3 Tools/build_strokes.py kanji/     # or use an unpacked kanji/ directory
```
