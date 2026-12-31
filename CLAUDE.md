# CLAUDE.md

cortland_ui is a Flutter widget kit with a Mac-like look, shared by several apps. See README.md for the widgets.

## Rules

- **Flutter's conventions**: `onPressed`, `onChanged`, `child`, `value`. A null callback means disabled. Don't copy
  SwiftUI's API, and don't add replacements for `Row`, `Column` or `Padding`.
- **Same look on every platform**: Windows, macOS, iOS and Android. No macOS-only code or packages in `lib/`.
- **No Apple names or assets**: no "Mac", "Apple" or "Swift" in package or class names, and no SF Symbols or
  San Francisco font files. Widgets start with `Cortland`.
- **English** in code, comments, the sample and README.md. Keep README.ko.md in step with README.md.
- **No text in the widgets**: labels come from the app, so that it can translate them.
- **Nothing private** in files, commits or issues: the repository is to become public (issue #1).
- Apps use this package through a path, so renaming or removing something public breaks them. Say so when you do it.
- Missing widgets belong here, not in a single app.

## Structure

- `lib/src/theme.dart`: colors, text styles and sizes (`CortlandMetrics.desktop` and `.touch`). Widgets take every
  color and size from here.
- `lib/src/pressable.dart`: hover, press, focus and keyboard behavior, and the focus ring. Use it for new widgets.
- `lib/src/glyphs.dart`: small marks drawn in code. The package has no icon font.
- Editing text is left to `CupertinoTextField`.
- `example/`: the sample app. Every widget is on its Widgets page.

## Adding or changing a widget

1. Write it in `lib/src/`, export it in `lib/cortland_ui.dart`, and add it to the sample and both READMEs.
2. Cover mouse, keyboard, disabled state, semantics, light, dark and touch sizes.
3. Run the checks:

```
dart format lib test example/lib example/test
flutter analyze
flutter test
cd example && flutter test
```

4. Look at it. `SHOTS=<existing folder> flutter test` in `example/` saves the pages as PNG files (shadows look hard
   there). Or run `flutter run -d windows` or `-d macos`.

The moving progress bar never settles, so tests that show it can't use `pumpAndSettle`.
