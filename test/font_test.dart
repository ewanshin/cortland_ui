import 'package:cortland_ui/cortland_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The styles of all text on the screen, menus and dialogs included.
Set<(String?, String?)> fonts(WidgetTester tester) {
  final found = <(String?, String?)>{};
  void add(InlineSpan span, TextStyle? parent) {
    final style = parent?.merge(span.style) ?? span.style;
    if (span is! TextSpan) return;
    if (span.text?.isNotEmpty ?? false) found.add((style?.fontFamily, style?.fontFamilyFallback?.join()));
    span.children?.forEach((child) => add(child, style));
  }

  for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
    add(text.text, null);
  }
  for (final text in tester.widgetList<EditableText>(find.byType(EditableText))) {
    found.add((text.style.fontFamily, text.style.fontFamilyFallback?.join()));
  }
  return found;
}

void main() {
  Widget everything(CortlandThemeData theme) => CortlandTheme(
    data: theme,
    child: CupertinoApp(
      home: CortlandSurface(
        child: Row(
          children: [
            const CortlandSidebar(children: [CortlandSidebarHeader('Header')]),
            Expanded(
              child: Column(
                children: [
                  CortlandButton(onPressed: () {}, child: const Text('Button')),
                  CortlandButton.primary(small: true, onPressed: () {}, child: const Text('Small')),
                  CortlandComboBox<int>(value: 1, items: const [1, 2], itemLabel: (n) => 'Item $n', onChanged: (_) {}),
                  CortlandSegmentedControl<int>(
                    value: 1,
                    items: const [1, 2],
                    itemLabel: (n) => '$n',
                    onChanged: (_) {},
                  ),
                  CortlandCheckbox(value: true, onChanged: (_) {}, child: const Text('Checkbox')),
                  const CortlandTextField(placeholder: 'Placeholder'),
                  const CortlandListSection(
                    header: Text('Header'),
                    footer: Text('Footer'),
                    children: [CortlandListTile(title: Text('Title'), subtitle: Text('Sub'), trailing: Text('End'))],
                  ),
                  Builder(
                    builder: (context) => CortlandButton(
                      onPressed: () => showCortlandDialog<void>(
                        context: context,
                        builder: (_) => const CortlandDialog(title: Text('T'), content: Text('C'), actions: []),
                      ),
                      child: const Text('Ask'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  for (final (name, theme) in [
    ('light', CortlandThemeData.light(fontFamily: 'Main', fontFamilyFallback: const ['Spare'])),
    ('dark', CortlandThemeData.dark(fontFamily: 'Main', fontFamilyFallback: const ['Spare'])),
  ]) {
    testWidgets('the fonts of the $name theme reach every widget, menus and dialogs', (tester) async {
      await tester.pumpWidget(everything(theme));
      expect(fonts(tester), {('Main', 'Spare')});
      await tester.tap(find.byType(CortlandComboBox<int>));
      await tester.pumpAndSettle();
      expect(fonts(tester), {('Main', 'Spare')});
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ask'));
      await tester.pumpAndSettle();
      expect(find.text('C'), findsOneWidget);
      expect(fonts(tester), {('Main', 'Spare')});
    });
  }

  testWidgets('without fonts, the platform decides', (tester) async {
    expect(CortlandThemeData.light().body.fontFamily, '.AppleSystemUIFont');
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS, TargetPlatform.iOS}));

  testWidgets('without fonts, other platforms use the bundled one', (tester) async {
    expect(CortlandThemeData.dark().body.fontFamily, 'packages/cortland_ui/Pretendard');
  }, variant: const TargetPlatformVariant({TargetPlatform.windows, TargetPlatform.android}));
}
