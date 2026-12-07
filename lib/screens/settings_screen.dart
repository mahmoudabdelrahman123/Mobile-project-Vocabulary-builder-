import 'package:flutter/material.dart';

import '../strings.dart';

/// Settings tab: the language of the interface.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStrings s = stringsOf(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('settingsTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          Text(
            s.t('language'),
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: <Widget>[
                _buildLanguageRow(
                  context: context,
                  label: s.t('english'),
                  code: 'en',
                  s: s,
                ),
                Divider(height: 1, color: scheme.outlineVariant),
                _buildLanguageRow(
                  context: context,
                  label: s.t('arabic'),
                  code: 'ar',
                  s: s,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            s.t('languageHint'),
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageRow({
    required BuildContext context,
    required String label,
    required String code,
    required AppStrings s,
  }) {
    final bool selected = LanguageController.instance.code == code;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 16,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? scheme.secondary : scheme.onSurface,
        ),
      ),
      trailing: selected
          ? Icon(Icons.check_circle, color: scheme.secondary)
          : Icon(Icons.circle_outlined, color: scheme.outline),
      onTap: () => LanguageController.instance.setLanguage(code),
    );
  }
}
