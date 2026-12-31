import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cortland_ui/cortland_ui.dart';

/// A settings page.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _language = 'System default';
  int _lock = 5;
  bool _startup = false;
  bool _biometric = true;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Settings', style: CortlandTheme.of(context).title),
              const SizedBox(height: 20),
              CortlandListSection(
                header: const Text('General'),
                children: [
                  CortlandListTile(
                    title: const Text('Language'),
                    trailing: CortlandComboBox<String>(
                      semanticLabel: 'Language',
                      value: _language,
                      items: const ['System default', '한국어', 'English', '日本語'],
                      itemLabel: (language) => language,
                      onChanged: (value) => setState(() => _language = value),
                    ),
                  ),
                  CortlandListTile(
                    title: const Text('Open at login'),
                    trailing: CortlandSwitch(
                      semanticLabel: 'Open at login',
                      value: _startup,
                      onChanged: (value) => setState(() => _startup = value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              CortlandListSection(
                header: const Text('Security'),
                footer: const Text('Unlocking asks for the master password again.'),
                children: [
                  CortlandListTile(
                    title: const Text('Auto-lock'),
                    subtitle: const Text('When the app is not in use'),
                    trailing: CortlandComboBox<int>(
                      semanticLabel: 'Auto-lock',
                      value: _lock,
                      items: const [1, 5, 10, 30],
                      itemLabel: (minutes) => '$minutes min',
                      onChanged: (value) => setState(() => _lock = value),
                    ),
                  ),
                  CortlandListTile(
                    title: const Text('Unlock with biometrics'),
                    trailing: CortlandSwitch(
                      semanticLabel: 'Unlock with biometrics',
                      value: _biometric,
                      onChanged: (value) => setState(() => _biometric = value),
                    ),
                  ),
                  CortlandListTile(
                    title: const Text('Master password'),
                    trailing: CortlandButton(onPressed: () {}, child: const Text('Change…')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
