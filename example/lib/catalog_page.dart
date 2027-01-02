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
  String _account = 'Savings';
  int _row = 0;
  int _card = 0;
  String _mode = 'Normal';
  final _picked = {'Movie'};
  String _answer = '';
  double _length = 20;
  bool _sync = true;
  int? _file;
  final _open = {'Videos'};
  int _tab = 0;
  String _size = 'Medium';
  final _filters = {'Videos'};
  final _order = ['Inbox', 'Drafts', 'Sent'];
  String _sort = 'Newest';
  bool? _backup = true;
  int? _color = 1;
  bool _calendarOpen = false;
  DateTime _day = DateTime(2026, 10, 13);
  CortlandTime _time = const CortlandTime(9, 30);
  (DateTime, DateTime) _range = (DateTime(2026, 10, 1), DateTime(2026, 10, 13));
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  static const _tree = [
    ('Videos', 'Movie.mp4', '1.2 GB'),
    ('Videos', 'Trailer.mp4', '80 MB'),
    ('Notes', 'Plan.txt', '4 KB'),
  ];

  /// The visible rows of the table: a folder, or a file with its size.
  List<(String, String?, String)> get _lines => [
    for (final folder in {for (final file in _tree) file.$1}) ...[
      (folder, null, ''),
      if (_open.contains(folder))
        for (final file in _tree)
          if (file.$1 == folder) file,
    ],
  ];

  void _toggle(String folder) => setState(() => _open.remove(folder) || _open.add(folder));

  Future<void> _menu(Offset position) async {
    final picked = await showCortlandMenu<String>(
      context: context,
      position: position,
      items: const [
        CortlandMenuItem(value: 'Copied', label: 'Copy', icon: Icon(CupertinoIcons.doc_on_doc)),
        CortlandMenuItem(value: 'Moved', label: 'Move', enabled: false),
        CortlandMenuDivider(),
        CortlandMenuItem(value: 'Deleted', label: 'Delete', destructive: true),
      ],
    );
    if (mounted && picked != null) setState(() => _answer = picked);
  }

  static const _files = ['Movie', 'Trailer', 'Interview'];

  static const _cities = ['서울', 'Berlin', 'London', 'New York', 'Paris', 'Singapore', 'Tokyo'];

  void _press() => setState(() => _pressed++);

  Future<void> _ask() async {
    final delete = await showCortlandDialog<bool>(
      context: context,
      builder: (context) => CortlandDialog(
        title: const Text('Delete this file?'),
        content: const Text('You can’t undo this action.'),
        actions: [
          CortlandButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          CortlandButton.primary(
            autofocus: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (mounted) setState(() => _answer = delete == true ? 'Deleted' : 'Cancelled');
  }

  Future<void> _openSheet() => showCortlandSheet<void>(
    context: context,
    builder: (context) => CortlandSheet(
      title: const Text('Subtitles'),
      actions: [CortlandButton.primary(onPressed: () => Navigator.pop(context), child: const Text('Done'))],
      child: const CortlandListSection(
        children: [
          CortlandListTile(title: Text('Spoken language'), trailing: Text('English')),
          CortlandListTile(title: Text('Translate to'), trailing: Text('한국어')),
        ],
      ),
    ),
  );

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
          CortlandIconButton(icon: const Icon(CupertinoIcons.share), tooltip: 'Share', onPressed: _press),
          const CortlandButton(onPressed: null, child: Text('Disabled')),
          const CortlandButton.primary(onPressed: null, child: Text('Disabled')),
        ]),
        _group('Small buttons', [
          CortlandButton.primary(small: true, onPressed: _press, child: const Text('Download')),
          CortlandButton(small: true, onPressed: _press, child: const Text('Change')),
          CortlandButton.destructive(small: true, onPressed: _press, child: const Text('Delete')),
          const CortlandButton(small: true, onPressed: null, child: Text('Disabled')),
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
          CortlandComboBox<String>(
            semanticLabel: 'Account',
            value: _account,
            items: const ['Wallet', 'Checking', 'Savings', 'Credit card'],
            itemLabel: (account) => account,
            itemSection: (account) => account == 'Checking' || account == 'Savings' ? 'Bank' : null,
            onChanged: (value) => setState(() => _account = value),
          ),
          CortlandComboBox<int>(value: 1, items: const [1], itemLabel: (_) => 'Disabled', onChanged: null),
        ]),
        _group('Table (right click for a menu)', [
          SizedBox(
            width: 420,
            height: 180,
            child: CortlandTable(
              semanticLabel: 'Files',
              columns: const [
                CortlandTableColumn(label: 'Name', width: 160, expands: true),
                CortlandTableColumn(label: 'Size', width: 80, alignment: AlignmentDirectional.centerEnd),
              ],
              rowCount: _lines.length,
              rowLabel: (row) => _lines[row].$2 ?? _lines[row].$1,
              isOpen: (row) => _lines[row].$2 == null ? _open.contains(_lines[row].$1) : null,
              depthOf: (row) => _lines[row].$2 == null ? 0 : 1,
              selected: _file,
              onSelected: (row) => setState(() => _file = row),
              onPressed: (row) => _lines[row].$2 == null ? _toggle(_lines[row].$1) : null,
              onToggle: (row) => _toggle(_lines[row].$1),
              onMenu: (row, position) => _menu(position),
              cellBuilder: (context, row, column) {
                final (folder, file, size) = _lines[row];
                if (column == 1) return Text(size, style: theme.small);
                return Row(
                  children: [
                    if (file != null) const SizedBox(width: 16),
                    CortlandDisclosure(open: file == null ? _open.contains(folder) : null),
                    const SizedBox(width: 4),
                    Flexible(child: Text(file ?? folder)),
                  ],
                );
              },
            ),
          ),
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
        _group('Text fields with a label', const [
          SizedBox(
            width: 220,
            child: CortlandTextField(label: 'Name', helperText: 'As on the card'),
          ),
          SizedBox(
            width: 220,
            child: CortlandTextField(label: 'Website', errorText: 'This is not an address'),
          ),
          SizedBox(width: 220, child: CortlandTextField(label: 'Notes', minLines: 2, maxLines: 6)),
        ]),
        _group('Labels and forms', [
          CortlandLabeled(
            label: 'Color',
            child: CortlandColorPicker(
              colors: const [
                Color(0xFFE53935),
                Color(0xFFFB8C00),
                Color(0xFF43A047),
                Color(0xFF1E88E5),
                Color(0xFF8E24AA),
              ],
              selected: _color,
              noneLabel: 'Auto',
              onChanged: (i) => setState(() => _color = i),
            ),
          ),
          const SizedBox(height: 12),
          CortlandLabeled(
            label: 'Account',
            helperText: 'Where the money goes',
            child: CortlandComboBox<String>(
              value: _account,
              items: const ['Savings', 'Checking'],
              itemLabel: (account) => account,
              onChanged: (account) => setState(() => _account = account),
            ),
          ),
          SizedBox(
            width: 220,
            child: Form(
              key: _form,
              child: CortlandTextFormField(
                controller: _email,
                label: 'Email',
                helperText: 'Press Check',
                validator: (text) => text.contains('@') ? null : 'This is not an address',
              ),
            ),
          ),
          CortlandButton(onPressed: () => _form.currentState!.validate(), child: const Text('Check')),
        ]),
        _group('Slider', [
          SizedBox(
            width: 220,
            child: CortlandSlider(
              semanticLabel: 'Length',
              value: _length,
              min: 8,
              max: 64,
              divisions: 56,
              onChanged: (value) => setState(() => _length = value),
            ),
          ),
          Text('${_length.round()}'),
        ]),
        _group('Icon buttons and messages', [
          CortlandIconButton(icon: const Icon(CupertinoIcons.add), tooltip: 'Add', onPressed: _press),
          CortlandMenuButton<String>(
            icon: const Icon(CupertinoIcons.ellipsis),
            tooltip: 'More',
            items: const [
              CortlandMenuItem(value: 'Renamed', label: 'Rename…'),
              CortlandMenuDivider(),
              CortlandMenuItem(value: 'Deleted', label: 'Delete', destructive: true),
            ],
            onSelected: (value) => setState(() => _answer = value),
          ),
          CortlandButton(
            icon: const Icon(CupertinoIcons.doc_on_doc),
            onPressed: () =>
                CortlandMessages.of(context)
                    .show('Copied', actionLabel: 'Undo', onAction: () => setState(() => _answer = 'Undone')),
            child: const Text('Copy'),
          ),
        ]),
        _group('Segmented control', [
          CortlandSegmentedControl<String>(
            value: _mode,
            items: const ['Small', 'Normal', 'High quality'],
            itemLabel: (mode) => mode,
            onChanged: (mode) => setState(() => _mode = mode),
          ),
          CortlandSegmentedControl<int>(
            value: 1,
            items: const [1, 2],
            itemLabel: (n) => 'Disabled $n',
            onChanged: null,
          ),
        ]),
        _group('Checkboxes', [
          CortlandCheckbox(
            value: _picked.isEmpty
                ? false
                : _picked.length == _files.length
                ? true
                : null,
            onChanged: (all) => setState(() => all ? _picked.addAll(_files) : _picked.clear()),
            child: const Text('All'),
          ),
          for (final file in _files)
            CortlandCheckbox(
              value: _picked.contains(file),
              onChanged: (on) => setState(() => on ? _picked.add(file) : _picked.remove(file)),
              child: Text(file),
            ),
          const CortlandCheckbox(value: true, onChanged: null, child: Text('Disabled')),
        ]),
        _group('Progress bars', const [
          SizedBox(width: 220, child: CortlandProgressBar(value: 0.45, semanticLabel: 'Known progress')),
          SizedBox(width: 220, child: CortlandProgressBar(semanticLabel: 'Unknown progress')),
          CortlandProgressRing(value: 0.3, semanticLabel: 'Time left'),
        ]),
        _group('Popover and calendar', [
          CortlandPopover(
            open: _calendarOpen,
            onClose: () => setState(() => _calendarOpen = false),
            popover: Padding(
              padding: const EdgeInsets.all(8),
              child: CortlandCalendar(
                selected: _day,
                locale: const Locale('en'),
                previousMonthLabel: 'Previous month',
                nextMonthLabel: 'Next month',
                onPick: (day) => setState(() {
                  _day = day;
                  _calendarOpen = false;
                }),
              ),
            ),
            child: CortlandButton(
              onPressed: () => setState(() => _calendarOpen = !_calendarOpen),
              child: Text('${_day.year}-${_day.month}-${_day.day}'),
            ),
          ),
          const SizedBox(height: 12),
          for (final style in CortlandDateTimeStyle.values) ...[
            CortlandDateTimeField(
              date: _day,
              time: _time,
              style: style,
              locale: const Locale('en'),
              todayLabel: 'Today',
              yesterdayLabel: 'Yesterday',
              nowLabel: 'Now',
              previousMonthLabel: 'Previous month',
              nextMonthLabel: 'Next month',
              onDate: (day) => setState(() => _day = day),
              onTime: (time) => setState(() => _time = time),
            ),
            const SizedBox(height: 12),
          ],
          Builder(
            builder: (context) => CortlandButton(
              onPressed: () async {
                final box = context.findRenderObject()! as RenderBox;
                final picked = await showCortlandDateRangePopover(
                  context: context,
                  anchor: box.localToGlobal(Offset.zero) & box.size,
                  from: _range.$1,
                  to: _range.$2,
                  locale: const Locale('en'),
                  quickRanges: [(label: 'Last 7 days', from: DateTime(2026, 10, 7), to: DateTime(2026, 10, 13))],
                  barrierLabel: 'Close',
                  applyLabel: 'Apply',
                  cancelLabel: 'Cancel',
                  pickEndLabel: 'Pick the end date',
                  daysLabel: (days) => '$days days',
                  previousMonthLabel: 'Previous month',
                  nextMonthLabel: 'Next month',
                );
                if (picked != null) setState(() => _range = picked);
              },
              child: Text('${_range.$1.month}/${_range.$1.day} ~ ${_range.$2.month}/${_range.$2.day}'),
            ),
          ),
        ]),
        _group('Tooltip, dialog and sheet', [
          CortlandTooltip(
            message: 'Shown when the pointer rests here',
            child: CortlandButton(onPressed: _press, child: const Text('Point here')),
          ),
          CortlandButton(onPressed: _ask, child: const Text('Dialog…')),
          CortlandButton(onPressed: _openSheet, child: const Text('Sheet…')),
          CortlandButton(
            onPressed: () async {
              final ok = await showCortlandConfirm(
                context: context,
                title: 'Archive the account?',
                message: 'It leaves the sidebar but keeps its transactions.',
                confirmLabel: 'Archive',
                cancelLabel: 'Cancel',
              );
              if (mounted) setState(() => _answer = ok ? 'Archived' : 'Cancelled');
            },
            child: const Text('Confirm…'),
          ),
          CortlandButton(
            onPressed: () async {
              final name = await showCortlandTextPrompt(
                context: context,
                title: 'New tag',
                label: 'Name',
                confirmLabel: 'Add',
                cancelLabel: 'Cancel',
                validator: (text) => text.trim().isEmpty ? 'Type a name' : null,
              );
              if (mounted && name != null) setState(() => _answer = name);
            },
            child: const Text('Prompt…'),
          ),
          Text(_answer),
        ]),
        _group('Choices', [
          for (final size in const ['Small', 'Medium', 'Large'])
            CortlandRadio<String>(
              value: size,
              groupValue: _size,
              onChanged: (value) => setState(() => _size = value),
              child: Text(size),
            ),
          const CortlandRadio<String>(value: 'Huge', groupValue: null, onChanged: null, child: Text('Disabled')),
          for (final kind in const ['Videos', 'Notes', 'Photos'])
            CortlandChip(
              label: Text(kind),
              selected: _filters.contains(kind),
              onPressed: () => setState(() => _filters.remove(kind) || _filters.add(kind)),
            ),
          CortlandChip(
            label: const Text('Tag'),
            icon: const Icon(CupertinoIcons.tag),
            onPressed: _press,
            onDeleted: _press,
            deleteLabel: 'Remove',
          ),
          SizedBox(
            width: 220,
            child: CortlandAutocomplete<String>(
              placeholder: 'City',
              optionsBuilder: (value) => value.text.isEmpty
                  ? const []
                  : _cities.where((city) => city.toLowerCase().contains(value.text.toLowerCase())),
              onSelected: (city) => setState(() => _city = city),
            ),
          ),
          CortlandButton(
            onPressed: () async {
              final picked = await showCortlandActionSheet<String>(
                context: context,
                title: const Text('Message'),
                actions: const [
                  CortlandSheetAction(value: 'Replied', label: 'Reply', icon: Icon(CupertinoIcons.reply)),
                  CortlandSheetAction(value: 'Deleted', label: 'Delete', destructive: true),
                ],
                cancelLabel: 'Cancel',
              );
              if (mounted && picked != null) setState(() => _answer = picked);
            },
            child: const Text('Action sheet…'),
          ),
        ]),
        _group('Groups', [
          SizedBox(
            width: 300,
            child: CortlandGroupBox(
              title: const Text('Download'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CortlandCheckbox(
                    value: _on,
                    onChanged: (v) => setState(() => _on = v),
                    child: const Text('Subtitles'),
                  ),
                  const CortlandDivider(space: 13),
                  CortlandDisclosureGroup(
                    title: const Text('Advanced'),
                    trailing: const Text('2'),
                    child: const Padding(padding: EdgeInsets.fromLTRB(26, 4, 8, 4), child: Text('Keep for 30 days')),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 260,
            child: CortlandReorderableList(
              shrinkWrap: true,
              onReorderItem: (from, to) => setState(() => _order.insert(to, _order.removeAt(from))),
              children: [
                for (final (index, name) in _order.indexed)
                  CortlandListTile(
                    key: ValueKey(name),
                    title: Text(name),
                    trailing: CortlandDragHandle(index: index, semanticLabel: 'Drag to reorder'),
                  ),
              ],
            ),
          ),
        ]),
        _group('Cards', [
          for (final (index, name) in const ['Groceries', 'Travel'].indexed)
            SizedBox(
              width: 200,
              child: CortlandCard(
                selected: _card == index,
                onPressed: () => setState(() => _card = index),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name),
                    const SizedBox(height: 8),
                    CortlandProgressBar(value: 0.3 + index * 0.4),
                  ],
                ),
              ),
            ),
        ]),
        _group('Top bar and tab bar', [
          SizedBox(
            width: 420,
            child: CortlandTopBar(
              leading: CortlandBackButton(onPressed: _press, semanticLabel: 'Back', label: 'Mail'),
              title: const Text('Drafts'),
              subtitle: const Text('4 drafts'),
              actions: [
                CortlandMenuButton<String>(
                  semanticLabel: 'Sort',
                  items: [
                    for (final sort in const ['Newest', 'Oldest'])
                      CortlandMenuItem(value: sort, label: sort, checked: sort == _sort),
                  ],
                  onSelected: (sort) => setState(() => _sort = sort),
                  child: const Icon(CupertinoIcons.ellipsis_circle),
                ),
                CortlandButton(onPressed: _press, child: const Text('Edit')),
              ],
              bottom: const CortlandTextField(placeholder: 'Search'),
            ),
          ),
          SizedBox(
            width: 360,
            child: CortlandTabBar(
              items: const [
                CortlandTabItem(icon: Icon(CupertinoIcons.tray), label: 'Inbox', badge: Text('3')),
                CortlandTabItem(icon: Icon(CupertinoIcons.paperplane), label: 'Sent'),
                CortlandTabItem(icon: Icon(CupertinoIcons.gear), label: 'Settings'),
              ],
              selected: _tab,
              onSelected: (tab) => setState(() => _tab = tab),
            ),
          ),
        ]),
        _group('Feedback', [
          const CortlandBadge(label: Text('7')),
          const CortlandActivityIndicator(semanticLabel: 'Loading'),
          CortlandButton(
            onPressed: () =>
                CortlandMessages.of(context)
                    .show('Message deleted', actionLabel: 'Undo', onAction: () => setState(() => _answer = 'Undone')),
            child: const Text('Message'),
          ),
          CortlandButton(
            onPressed: () => showCortlandBottomSheet<void>(
              context: context,
              builder: (context) => const Padding(
                padding: EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: CortlandListSection(
                  children: [
                    CortlandListTile(title: Text('Spoken language'), trailing: Text('English')),
                    CortlandListTile(title: Text('Translate to'), trailing: Text('한국어')),
                  ],
                ),
              ),
            ),
            child: const Text('Bottom sheet…'),
          ),
          CortlandContextMenu<String>(
            items: () => const [
              CortlandMenuItem(value: 'Copied', label: 'Copy'),
              CortlandMenuItem(value: 'Deleted', label: 'Delete', destructive: true),
            ],
            onSelected: (picked) => setState(() => _answer = picked),
            child: const Text('Right-click or hold here'),
          ),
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
                const SizedBox(height: 10),
                const CortlandDivider(),
                CortlandSwitchTile(
                  title: const Text('Synchronize'),
                  subtitle: const Text('Also over mobile data'),
                  value: _sync,
                  onChanged: (value) => setState(() => _sync = value),
                ),
                CortlandCheckboxTile(
                  title: const Text('Back up photos'),
                  subtitle: const Text('Tap the row to change it'),
                  value: _backup,
                  onChanged: (value) => setState(() => _backup = value),
                ),
                const CortlandExpander(
                  title: Text('What is new'),
                  child: Padding(padding: EdgeInsets.all(12), child: Text('A title that shows and hides more.')),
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
