# ZehnAI

A free AI study companion for Pakistani students, built in Flutter and powered by Google Gemini (`gemini-1.5-flash`).

Dark, orange-accented mobile UI with Home, Chat, Study tools, Career tools, and Daily Planner. Chat renders real Markdown, preserves history across tabs, and supports English, Urdu, and Roman Urdu/Hinglish.

## 1. Get a Gemini API key

1. Go to https://aistudio.google.com/app/apikey
2. Create a free API key
3. Copy the key (keep it private — never commit it)

## 2. Set up the project

This repo ships only the app-specific files (`lib/`, `pubspec.yaml`, etc.). Generate the platform folders (`android/`, `ios/`, `web/`) once with Flutter:

```bash
# Inside the extracted zehnai/ folder
flutter create --project-name zehnai --org com.zehnai .
flutter pub get
```

Answer "no" if asked to overwrite existing files — the ones in this repo are correct.

## 3. Run the app

The API key is injected at build time via `--dart-define`. It is never hardcoded.

```bash
# Android device / emulator
flutter run --dart-define=GEMINI_API_KEY=your_key_here

# Chrome (web)
flutter run -d chrome --dart-define=GEMINI_API_KEY=your_key_here

# Release APK
flutter build apk --release --dart-define=GEMINI_API_KEY=your_key_here
```

If you launch the app without a key, it opens normally but AI calls show a friendly setup message instead of crashing.

## 4. Project structure

```
lib/
  main.dart                 App entry, theme, providers
  theme/app_theme.dart      Dark theme + orange gradient tokens
  services/gemini_service.dart   Gemini API wrapper with error handling
  models/chat_message.dart
  providers/chat_provider.dart   Per-module chat history (kept alive across tabs)
  screens/
    splash_screen.dart
    home_shell.dart         Bottom nav with 5 tabs + fade transitions
    home_screen.dart        Greeting, compose bar, quick-action grid
    chat_screen.dart        Markdown, copy, module switcher, typing indicator
    study_screen.dart       Concept explainer + MCQ generator
    career_screen.dart      Resume builder + mock interview entry
    planner_screen.dart     Prompt cards that open Chat in planner mode
    resume_builder_screen.dart
    mcq_screen.dart
  widgets/
    brand_mark.dart         Gradient "Z" badge
    quick_action_tile.dart
    message_bubble.dart
    compose_bar.dart
    module_switcher.dart
```

## License

Free forever for students. No ads, no paywalls, no in-app purchases.
