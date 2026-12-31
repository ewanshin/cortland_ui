import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cortland_ui/cortland_ui.dart';

typedef _Account = ({String name, String user, String site});

/// A list next to its details. All data is made up.
class AccountsPage extends StatefulWidget {
  const AccountsPage({super.key});

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  static const List<_Account> _accounts = [
    (name: 'Example Mail', user: 'user@example.com', site: 'mail.example.com'),
    (name: 'Example Bank', user: 'sample-user', site: 'bank.example.com'),
    (name: 'Example Shop', user: 'user@example.com', site: 'shop.example.com'),
    (name: 'Example Forum', user: 'sample-user', site: 'forum.example.com'),
  ];

  _Account _selected = _accounts.first;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final found = _accounts.where((account) => account.name.contains(_query.trim())).toList();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 2,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: theme.content,
              border: Border(right: BorderSide(color: theme.separator)),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: CortlandSearchField(
                    placeholder: 'Search',
                    clearLabel: 'Clear',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                    children: [
                      for (final account in found)
                        CortlandListTile(
                          leading: const Icon(CupertinoIcons.person_crop_circle),
                          title: Text(account.name),
                          subtitle: Text(account.user),
                          selected: account == _selected,
                          onTap: () => setState(() => _selected = account),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(_selected.name, style: theme.title),
              const SizedBox(height: 16),
              CortlandListSection(
                children: [
                  CortlandListTile(title: const Text('User name'), trailing: Text(_selected.user)),
                  const CortlandListTile(title: Text('Password'), trailing: Text('••••••••')),
                  CortlandListTile(title: const Text('Website'), trailing: Text(_selected.site)),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  CortlandButton(onPressed: () {}, child: const Text('Edit')),
                  CortlandButton.primary(onPressed: () {}, child: const Text('Copy Password')),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
