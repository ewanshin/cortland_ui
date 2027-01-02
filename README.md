# cortland_ui

English | [한국어](README.ko.md)

Flutter widgets with a Mac-like look. They are used like any other Flutter widget, and look the same on
Windows, macOS, iOS and Android.

> **Early version (0.1).** Names and behavior may still change between versions. It has been run on Windows only so far.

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
    git:
      url: https://github.com/ewanshin/cortland_ui.git
      ref: main
```

The package is not on pub.dev. Names may still change, so put a commit hash in `ref` to stay on one version.

To work on the package and an app side by side, use a local copy instead:

```yaml
dependencies:
  cortland_ui:
    path: ../cortland_ui
```

Then import it:

```dart
import 'package:cortland_ui/cortland_ui.dart';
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
| `CortlandButton` | Standard, `.primary`, `.destructive` and `.plain`, each also `small` |
| `CortlandIconButton` | A plain button with only an icon. Its tooltip shows on hover and is read by screen readers |
| `CortlandComboBox` | Opens with the current item over the button. Arrow keys, Home, End, Enter, Esc, type-to-find. Optional section headings (`itemSection`) |
| `CortlandSwitch` | On/off |
| `CortlandCheckbox` | On, off and mixed, with an optional label |
| `CortlandSegmentedControl` | Picks one of a few visible choices. Left and right arrow keys |
| `CortlandRadio` | One of several choices, with an optional label. Space or Enter picks |
| `CortlandChip` | A small rounded filter or choice, optionally removable |
| `CortlandProgressBar`, `CortlandProgressRing` | Known or unknown progress, and a small ring |
| `CortlandTooltip` | Help text on hover, or on a long press |
| `CortlandPopover`, `CortlandPopoverLayout` | A panel floating below a widget, above or pushed in when there is no room, clear of the keyboard and the notch; closes on a tap outside, Esc and scrolling. `groupId` shares the inside with other tap regions |
| `CortlandCalendar` | A month to pick a day from, or to show a range; month and day names from `intl` in the given locale, weeks from `firstDayOfWeek`. Days carry the test keys `dtc_day_yyyy-MM-dd`. The app loads intl's date data (flutter_localizations does) |
| `CortlandDateTimeField`, `CortlandTime`, `CortlandDateTimeStyle` | A date, a time or both: on the desktop one box whose parts are clicked and changed with the arrow keys and digits, with a calendar below; on touch a chip that opens a calendar and one that opens a wheel. Names and order from `intl` in the given locale; 12- or 24-hour clock from the app |
| `showCortlandDateRangePopover` | A panel below a widget to pick a range of days on a calendar, with the two ends above it and optional quick ranges; returns the range on Apply |
| `showCortlandDialog`, `CortlandDialog` | A short question with buttons. Esc cancels |
| `showCortlandConfirm` | A yes-or-no question: true for the confirm button, false for Cancel and Esc; `destructive` colors it red |
| `showCortlandTextPrompt` | Asks for one line of text, with an optional check that keeps the dialog open; null on Cancel |
| `showCortlandSheet`, `CortlandSheet` | A larger panel for settings and forms. Esc closes |
| `CortlandTextField`, `CortlandSearchField` | Text input with an optional label, help and error text, one or more lines, and input formatters; search |
| `CortlandTextFormField` | A `CortlandTextField` in a `Form`: `validate()` shows the validator's message in place of the help text |
| `CortlandLabeled` | A label above any control (a combo box, a date field) and help or error text below it, drawn like the text field's |
| `CortlandAutocomplete` | A text field that suggests matches below it. Arrow keys, Enter, Esc |
| `CortlandGroupBox`, `CortlandDivider` | A titled rounded box for related controls; a thin line |
| `CortlandCard` | A rounded box that opens something when pressed, with a selected border |
| `CortlandDisclosureGroup` | A title that shows or hides what is below it |
| `CortlandReorderableList`, `CortlandDragHandle` | Rows put in order by dragging their handles |
| `showCortlandActionSheet` | A few actions in a panel at the bottom, with Cancel |
| `CortlandSlider` | Picks a number from a range. Arrow keys |
| `CortlandMessages` | Short messages at the bottom of the window, with an optional action. Put it above the app's pages (for example in `builder`) so that messages stay above pages that open or close; `show(messageKey:)` keys the text for tests, and `maybeOf` gives the host or null |
| `CortlandMessagesClearance` | Keeps messages above a bar or panel at the bottom of the window; `CortlandTabBar` and `showCortlandBottomSheet` use it already |
| `CortlandExpander` | A plain title that shows and hides more |
| `CortlandPage`, `CortlandTopBar` | A page clear of the notch and the keyboard, with a top bar and a drawer for narrow windows. The bar's title stays in the middle while the buttons beside it leave room; `subtitle` goes under the title and `bottom` (a search field, say) under both |
| `CortlandSwitchTile` | A settings row with a switch |
| `CortlandCheckboxTile` | A list row with a checkbox; a tap anywhere on the row toggles it, a `trailing` button keeps its own taps, and `indent` nests it |
| `CortlandColorPicker` | Round color swatches to pick one of the app's colors by index, with an optional none swatch |
| `CortlandListTile`, `CortlandListSection` | List rows, and rounded groups for settings pages |
| `CortlandTable`, `CortlandDisclosure` | Many rows in columns, also as a tree. Arrow keys, Page Up and Down, Home, End, Enter |
| `showCortlandMenu` | A menu at a place, such as for a right click. Arrow keys, Enter, Esc |
| `CortlandMenuButton`, `CortlandContextMenu` | A button that opens a menu below itself; a menu on a right click or a press and hold. Items can show a check mark |
| `showCortlandBottomSheet` | A panel that slides up from the bottom, as on a phone. Esc, a tap above it or a swipe down closes it |
| `CortlandBackButton` | Goes back one page, with the arrow and an optional label such as the name of the page before; put it in `CortlandTopBar.leading` |
| `CortlandTabBar`, `CortlandTabItem` | Pages at the bottom of a phone screen, with optional badges |
| `CortlandBadge`, `CortlandActivityIndicator` | A small red count, with a dark label on a light color; a spinning mark for loading |
| `CortlandSidebar`, `CortlandSidebarHeader`, `CortlandSidebarItem` | Navigation at the left |
| `CortlandTheme`, `CortlandThemeData`, `CortlandMetrics` | Colors, text styles, sizes (`desktop`, `touch`) |

## Font

Apple platforms use the system font. Other platforms use Pretendard (SIL OFL 1.1), bundled in `fonts/`.

`CortlandThemeData.light` and `.dark` take a `fontFamily` and a `fontFamilyFallback`. The fallback is mainly for
widget tests that save pictures: `flutter test` doesn't look for missing characters in the system's fonts.

## License

[MIT](LICENSE). The bundled Pretendard font is under the [SIL Open Font License 1.1](fonts/OFL.txt).

## Tests

```
flutter test
cd example && flutter test
```

Set the environment variable `SHOTS=<folder>` to save the sample's pages as PNG files.

---

An independent project, not affiliated with Apple. Mac, macOS and iOS are trademarks of Apple Inc.
