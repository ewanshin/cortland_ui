import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cortland_ui/cortland_ui.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'accounts_page.dart';
import 'catalog_page.dart';
import 'settings_page.dart';

// The date widgets name months and days with intl, whose date data an app loads once (flutter_localizations
// does it for its languages).
Future<void> main() async {
  await initializeDateFormatting();
  runApp(const SampleApp());
}

enum SamplePage { catalog, settings, accounts }

/// Accent colors to try in the sample.
enum SampleAccent {
  blue('Blue', Color(0xFF007AFF), Color(0xFF0A84FF)),
  amber('Amber', Color(0xFFE08A1E), Color(0xFFE8A04A)),
  green('Green', Color(0xFF248A3D), Color(0xFF30A14E)),
  purple('Purple', Color(0xFF8944AB), Color(0xFFA35CC7));

  const SampleAccent(this.label, this.light, this.dark);
  final String label;
  final Color light;
  final Color dark;
}

class SampleApp extends StatefulWidget {
  const SampleApp({super.key, this.page = SamplePage.catalog, this.dark = false});

  final SamplePage page;
  final bool dark;

  @override
  State<SampleApp> createState() => _SampleAppState();
}

class _SampleAppState extends State<SampleApp> {
  late SamplePage _page = widget.page;
  late bool _dark = widget.dark;
  bool _touch = false;
  SampleAccent _accent = SampleAccent.blue;

  @override
  Widget build(BuildContext context) {
    final metrics = _touch ? CortlandMetrics.touch : CortlandMetrics.desktop;
    final theme = _dark
        ? CortlandThemeData.dark(accent: _accent.dark, metrics: metrics)
        : CortlandThemeData.light(accent: _accent.light, metrics: metrics);
    return CortlandTheme(
      data: theme,
      child: CupertinoApp(
        title: 'cortland_ui sample',
        debugShowCheckedModeBanner: false,
        theme: CupertinoThemeData(brightness: theme.brightness, primaryColor: theme.accent),
        builder: (context, child) => CortlandMessages(child: child!),
        home: CortlandSurface(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CortlandSidebar(
                bottom: [_item(SamplePage.settings, CupertinoIcons.gear, 'Settings')],
                children: [
                  const CortlandSidebarHeader('Sample'),
                  _item(SamplePage.catalog, CupertinoIcons.square_grid_2x2, 'Widgets'),
                  _item(SamplePage.accounts, CupertinoIcons.lock, 'Accounts'),
                ],
              ),
              Expanded(
                child: SafeArea(
                  left: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _toolbar(theme),
                      Expanded(
                        child: switch (_page) {
                          SamplePage.catalog => const CatalogPage(),
                          SamplePage.settings => const SettingsPage(),
                          SamplePage.accounts => const AccountsPage(),
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(SamplePage page, IconData icon, String label) => CortlandSidebarItem(
    icon: Icon(icon),
    label: label,
    selected: _page == page,
    onTap: () => setState(() => _page = page),
  );

  Widget _toolbar(CortlandThemeData theme) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: theme.separator)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Wrap(
        spacing: 20,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _labeled(
            'Accent',
            CortlandComboBox<SampleAccent>(
              semanticLabel: 'Accent',
              value: _accent,
              items: SampleAccent.values,
              itemLabel: (accent) => accent.label,
              onChanged: (accent) => setState(() => _accent = accent),
            ),
          ),
          _labeled(
            'Touch size',
            CortlandSwitch(
              semanticLabel: 'Touch size',
              value: _touch,
              onChanged: (value) => setState(() => _touch = value),
            ),
          ),
          _labeled(
            'Dark mode',
            CortlandSwitch(
              semanticLabel: 'Dark mode',
              value: _dark,
              onChanged: (value) => setState(() => _dark = value),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _labeled(String label, Widget child) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ExcludeSemantics(child: Text(label)),
      const SizedBox(width: 8),
      child,
    ],
  );
}
