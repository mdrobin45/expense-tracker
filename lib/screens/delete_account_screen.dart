import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _confirm = TextEditingController();
  bool _exportFirst = false;
  bool _busy = false;

  @override
  void dispose() {
    _confirm.dispose();
    super.dispose();
  }

  bool get _confirmed => _confirm.text.trim() == 'DELETE';

  Future<void> _delete() async {
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    if (_exportFirst) {
      await Clipboard.setData(ClipboardData(text: state.exportCsv()));
    }
    try {
      await state.deleteAccount();
    } catch (e) {
      debugPrint('Could not delete cloud backup: $e');
      if (mounted) setState(() => _busy = false);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(const SnackBar(
        content: Text("Couldn't delete your cloud backup. The data on this "
            "phone wasn't touched. Check your connection and try again."),
      ));
      return;
    }
    navigator.popUntil((route) => route.isFirst);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(_exportFirst
          ? 'Account deleted. Your CSV export is on the clipboard.'
          : 'Account deleted.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final email = state.profile?.email ?? '';
    final items = [
      '${state.expenses.length} expenses and ${state.incomes.length} income records',
      'Budgets, categories and alerts',
      if (state.backupConnected) 'Your cloud backup in ${state.backupEmail}',
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const TopBar(title: 'Delete account', leading: BackButtonSquare()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  AppCard(
                    radius: 22,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const IconBadge(
                          icon: Icons.warning_amber_rounded,
                          fg: AppColors.redDeep,
                          bg: AppColors.redSoft,
                          size: 48,
                          radius: 16,
                          iconSize: 24,
                        ),
                        const SizedBox(height: 14),
                        Text("This can't be undone",
                            style: txt(19,
                                weight: FontWeight.w700, spacing: -0.3)),
                        const SizedBox(height: 8),
                        Text(
                          'Deleting your account removes everything '
                          '${email.isEmpty ? 'stored in this app' : 'tied to $email'}'
                          '${state.backupConnected ? ' on this phone and in the cloud' : ' on this phone'}.',
                          style: txt(13, color: AppColors.muted, height: 20 / 13),
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1, color: AppColors.divider),
                        const SizedBox(height: 16),
                        for (final item in items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                const Icon(Icons.remove_circle_outline,
                                    size: 18, color: AppColors.red),
                                const SizedBox(width: 10),
                                Expanded(child: Text(item, style: txt(13))),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppCard(
                    radius: 22,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Type DELETE to confirm',
                            style: txt(13, weight: FontWeight.w600)),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _confirm,
                          textCapitalization: TextCapitalization.characters,
                          onChanged: (_) => setState(() {}),
                          style: txt(15, weight: FontWeight.w600, spacing: 1),
                          decoration: fieldDecoration('DELETE',
                              fill: AppColors.inputFill),
                        ),
                        const SizedBox(height: 14),
                        CheckRow(
                          value: _exportFirst,
                          label: 'Copy a CSV export to the clipboard first',
                          onChanged: (v) => setState(() => _exportFirst = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const InfoBanner(
                    icon: Icons.lightbulb_outline,
                    text: 'Just need a break? Signing out keeps your data on '
                        'this phone for when you come back.',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                children: [
                  PrimaryButton(
                    label: 'Delete my account',
                    color: AppColors.red,
                    shadow: false,
                    onPressed: _confirmed && !_busy ? _delete : null,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.ink,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        textStyle: txt(15, weight: FontWeight.w600),
                      ),
                      child: const Text('Keep my account'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
