# cortland_ui

English | [한국어](README.ko.md)

Flutter widgets with a Mac-like look. They are used like any other Flutter widget, and look the same on
Windows, macOS, iOS and Android.

## Run the sample

```
cd example
flutter run -d windows
```

The toolbar at the top switches the accent color, touch sizes and dark mode.

## Use it in an app

`pubspec.yaml`:

```yaml
dependencies:
  cortland_ui:
    path: ../cortland_ui
```

Put the theme around the app once, and wrap each page in a `CortlandSurface`. An existing `MaterialApp` can
stay, so an app can move over one page at a time.

```dart
CortlandTheme(
  data: CortlandThemeData.light(accent: const Color(0xFFE08A1E)),
  child: MaterialApp(home: CortlandSurface(child: ...)),
)

CortlandButton.primary(onPressed: save, child: const Text('Save'))

CortlandComboBox<int>(
  value: minutes,
  items: const [1, 5, 10],
  itemLabel: (m) => '$m min',
  onChanged: setMinutes,
)
```

A widget is disabled when its `onPressed` or `onChanged` is null.

## Widgets

| Widget | |
|---|---|
| `CortlandButton` | Standard, `.primary`, `.destructive` and `.plain` |
| `CortlandComboBox` | Opens with the current item over the button. Arrow keys, Home, End, Enter, Esc, type-to-find |
| `CortlandSwitch` | On/off |
| `CortlandTextField`, `CortlandSearchField` | Single-line input and search |
| `CortlandListTile`, `CortlandListSection` | List rows, and rounded groups for settings pages |
| `CortlandSidebar`, `CortlandSidebarHeader`, `CortlandSidebarItem` | Navigation at the left |
| `CortlandTheme`, `CortlandThemeData`, `CortlandMetrics` | Colors, text styles, sizes (`desktop`, `touch`) |

## Font

Apple platforms use the system font. Other platforms use Pretendard (SIL OFL 1.1), bundled in `fonts/`.

## Tests

```
flutter test
cd example && flutter test
```

Set the environment variable `SHOTS=<folder>` to save the sample's pages as PNG files.

---

An independent project, not affiliated with Apple. Mac, macOS and iOS are trademarks of Apple Inc.
