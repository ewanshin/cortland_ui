import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cortland_ui/cortland_ui.dart';

/// Every widget on one page.
class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  int _pressed = 0;
  bool _on = true;
  bool _off = false;
  int? _minutes = 5;
  String? _city;
  int _row = 0;

  static const _cities = ['서울', 'Berlin', 'London', 'New York', 'Paris', 'Singapore', 'Tokyo'];

  void _press() => setState(() => _pressed++);

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('Widgets', style: theme.title),
        const SizedBox(height: 20),
        _group('Buttons (pressed $_pressed times)', [
          CortlandButton.primary(onPressed: _press, child: const Text('Save')),
          CortlandButton(onPressed: _press, child: const Text('Cancel')),
          CortlandButton.destructive(onPressed: _press, child: const Text('Delete')),
          CortlandButton.plain(
            onPressed: _press,
            child: const Icon(CupertinoIcons.share, semanticLabel: 'Share'),
          ),
          const CortlandButton(onPressed: null, child: Text('Disabled')),
          const CortlandButton.primary(onPressed: null, child: Text('Disabled')),
        ]),
        _group('Combo boxes', [
          CortlandComboBox<int>(
            semanticLabel: 'Auto-lock',
            value: _minutes,
            items: const [1, 5, 10, 30, 60],
            itemLabel: (minutes) => 'After $minutes min',
            onChanged: (value) => setState(() => _minutes = value),
          ),
          CortlandComboBox<String>(
            semanticLabel: 'City',
            placeholder: 'Choose a city',
            value: _city,
            items: _cities,
            itemLabel: (city) => city,
            onChanged: (value) => setState(() => _city = value),
          ),
          CortlandComboBox<int>(value: 1, items: const [1], itemLabel: (_) => 'Disabled', onChanged: null),
        ]),
        _group('Switches', [
          CortlandSwitch(semanticLabel: 'On example', value: _on, onChanged: (value) => setState(() => _on = value)),
          CortlandSwitch(semanticLabel: 'Off example', value: _off, onChanged: (value) => setState(() => _off = value)),
          const CortlandSwitch(semanticLabel: 'Disabled example', value: true, onChanged: null),
        ]),
        _group('Text fields', const [
          SizedBox(width: 220, child: CortlandTextField(placeholder: 'Name')),
          SizedBox(width: 220, child: CortlandTextField(placeholder: 'Password', obscureText: true)),
          SizedBox(
            width: 220,
            child: CortlandSearchField(placeholder: 'Search', clearLabel: 'Clear'),
          ),
          SizedBox(width: 220, child: CortlandTextField(placeholder: 'Disabled', enabled: false)),
        ]),
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('List', style: theme.heading),
                const SizedBox(height: 10),
                for (final (index, name) in ['Inbox', 'Sent', 'Archive'].indexed)
                  CortlandListTile(
                    leading: const Icon(CupertinoIcons.tray),
                    title: Text(name),
                    subtitle: Text('${(index + 1) * 12} items'),
                    selected: _row == index,
                    onTap: () => setState(() => _row = index),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _group(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: CortlandTheme.of(context).heading),
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: children),
      ],
    ),
  );
}
