import 'package:flutter/material.dart';

import '../app_state.dart';
import '../format.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'budget_setup_screen.dart';
import 'delete_account_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editProfile(BuildContext context, AppState state) async {
    final result = await showDialog<UserProfile>(
      context: context,
      builder: (_) => _ProfileDialog(profile: state.profile!),
    );
    if (result != null) {
      state.updateProfile(name: result.name, email: result.email);
    }
  }

  Future<void> _changeBackupEmail(BuildContext context, AppState state) async {
    final email = await promptText(
      context,
      title: 'Backup account',
      initial: state.backupEmail ?? state.profile?.email ?? '',
      hint: 'you@example.com',
      keyboardType: TextInputType.emailAddress,
    );
    if (email == null || email.isEmpty) return;
    if (!context.mounted) return;
    if (!email.contains('@')) {
      showSnack(context, 'That email address does not look right.');
      return;
    }
    state.setBackupEmail(email);
  }

  Future<void> _pickCurrency(BuildContext context, AppState state) async {
    final code = await showOptionsSheet<String>(
      context,
      title: 'Currency',
      options: [
        for (final c in currencies)
          SheetOption(
            value: c.code,
            label: '${c.code} · ${c.symbol}',
            subtitle: c.name,
            selected: c.code == state.currencyCode,
          ),
      ],
    );
    if (code != null) state.setCurrency(code);
  }

  Future<void> _signOut(BuildContext context, AppState state) async {
    final ok = await confirmAction(
      context,
      title: 'Sign out?',
      message: 'Your data stays on this phone and will be here when you '
          'sign back in.',
      confirmLabel: 'Sign out',
    );
    if (ok) state.signOut();
  }

  void _openSettings(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ListenableBuilder(
        listenable: state,
        builder: (ctx, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Settings', style: txt(16, weight: FontWeight.w600)),
                const SizedBox(height: 8),
                _SettingRow(
                  label: 'Monthly budget',
                  value: state.monthlyBudget > 0
                      ? state.fmt(state.monthlyBudget)
                      : 'Off',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const BudgetSetupScreen()));
                  },
                ),
                const Divider(height: 1, color: AppColors.divider),
                _SettingRow(
                  label: 'Currency',
                  value: '${state.currency.code} · ${state.currency.symbol}',
                  onTap: () => _pickCurrency(ctx, state),
                ),
                const Divider(height: 1, color: AppColors.divider),
                SizedBox(
                  height: 52,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('Budget alerts at 80%',
                            style: txt(14, weight: FontWeight.w600)),
                      ),
                      PillSwitch(
                        value: state.alertAt80,
                        label: 'Budget alerts',
                        onChanged: state.setAlertAt80,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _lastBackupLabel(AppState state) {
    final last = state.lastBackup;
    if (last == null) return 'Not backed up yet';
    final now = DateTime.now();
    final when = isSameDay(last, now)
        ? 'today, ${timeLabel(last)}'
        : '${shortDate(last)}, ${timeLabel(last)}';
    return 'Last backup $when · ${state.recordCount()} records';
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final profile = state.profile!;
    final backupEmail = state.backupEmail ?? profile.email;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 100),
        children: [
          PageTitle(
            title: 'Profile',
            trailing: SquareIconButton(
              icon: Icons.settings_outlined,
              tooltip: 'Settings',
              onTap: () => _openSettings(context, state),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppCard(
                  radius: 22,
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.avatarBg,
                          shape: BoxShape.circle,
                        ),
                        child: Text(profile.initials,
                            style: txt(19,
                                weight: FontWeight.w700,
                                color: AppColors.primary)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(profile.name,
                                overflow: TextOverflow.ellipsis,
                                style: txt(17,
                                    weight: FontWeight.w600, spacing: -0.2)),
                            const SizedBox(height: 3),
                            Text(
                              profile.email.isEmpty
                                  ? 'No email added'
                                  : profile.email,
                              overflow: TextOverflow.ellipsis,
                              style: txt(13, color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                      SquareIconButton(
                        icon: Icons.edit_outlined,
                        tooltip: 'Edit profile',
                        size: 36,
                        radius: 12,
                        iconSize: 18,
                        onTap: () => _editProfile(context, state),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AppCard(
                  radius: 22,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconBadge(
                            icon: state.cloudBackup
                                ? Icons.cloud_done_outlined
                                : Icons.cloud_off_outlined,
                            fg: state.cloudBackup
                                ? AppColors.greenText
                                : AppColors.muted,
                            bg: state.cloudBackup
                                ? AppColors.greenSoft
                                : AppColors.softButton,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Cloud backup',
                                    style: txt(14, weight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text(
                                  state.cloudBackup
                                      ? 'On · backs up daily'
                                      : 'Off · data stays on this phone',
                                  style: txt(12,
                                      weight: FontWeight.w600,
                                      color: state.cloudBackup
                                          ? AppColors.greenText
                                          : AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                          PillSwitch(
                            value: state.cloudBackup,
                            activeColor: AppColors.green,
                            label: 'Cloud backup',
                            onChanged: state.setCloudBackup,
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Divider(height: 1, color: AppColors.divider),
                      ),
                      Row(
                        children: [
                          const IconBadge(
                            icon: Icons.mail_outline,
                            fg: AppColors.primary,
                            bg: AppColors.avatarBg,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Backup account',
                                    style: txt(12, color: AppColors.muted)),
                                const SizedBox(height: 2),
                                Text(
                                  backupEmail.isEmpty
                                      ? 'Not set'
                                      : backupEmail,
                                  overflow: TextOverflow.ellipsis,
                                  style: txt(14, weight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton(
                            onPressed: () =>
                                _changeBackupEmail(context, state),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.border),
                              minimumSize: const Size(0, 34),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              textStyle: txt(12, weight: FontWeight.w600),
                            ),
                            child: const Text('Change'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(_lastBackupLabel(state),
                                style: txt(12, color: AppColors.muted)),
                          ),
                          TextButton(
                            onPressed: state.cloudBackup
                                ? () async {
                                    await state.backUpNow();
                                    if (context.mounted) {
                                      showSnack(context, 'Backup complete');
                                    }
                                  }
                                : null,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 30),
                              textStyle: txt(12, weight: FontWeight.w600),
                            ),
                            child: const Text('Back up now'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('Preferences',
                    style: txt(12,
                        weight: FontWeight.w600, color: AppColors.muted)),
                const SizedBox(height: 8),
                AppCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Column(
                    children: [
                      _SettingRow(
                        label: 'Monthly budget',
                        value: state.monthlyBudget > 0
                            ? state.fmt(state.monthlyBudget)
                            : 'Off',
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const BudgetSetupScreen())),
                      ),
                      const Divider(height: 1, color: AppColors.divider),
                      _SettingRow(
                        label: 'Currency',
                        value:
                            '${state.currency.code} · ${state.currency.symbol}',
                        onTap: () => _pickCurrency(context, state),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('Account',
                    style: txt(12,
                        weight: FontWeight.w600, color: AppColors.muted)),
                const SizedBox(height: 8),
                AppCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Column(
                    children: [
                      _SettingRow(
                        label: 'Export expenses (CSV)',
                        icon: Icons.download_outlined,
                        onTap: () => copyToClipboard(
                          context,
                          state.exportCsv(),
                          '${state.recordCount()} records copied to clipboard as CSV',
                        ),
                      ),
                      const Divider(height: 1, color: AppColors.divider),
                      InkWell(
                        onTap: () => _signOut(context, state),
                        child: SizedBox(
                          height: 52,
                          width: double.infinity,
                          child: Center(
                            child: Text('Sign out',
                                style: txt(14, weight: FontWeight.w600)),
                          ),
                        ),
                      ),
                      const Divider(height: 1, color: AppColors.divider),
                      _SettingRow(
                        label: 'Delete account',
                        color: AppColors.red,
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const DeleteAccountScreen())),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.label,
    required this.onTap,
    this.value,
    this.icon = Icons.chevron_right,
    this.color = AppColors.ink,
  });

  final String label;
  final String? value;
  final VoidCallback onTap;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: txt(14, weight: FontWeight.w600, color: color)),
            ),
            if (value != null)
              Text(value!, style: txt(13, color: AppColors.muted)),
            const SizedBox(width: 6),
            Icon(icon,
                size: 18,
                color: color == AppColors.ink ? AppColors.muted : color),
          ],
        ),
      ),
    );
  }
}

class _ProfileDialog extends StatefulWidget {
  const _ProfileDialog({required this.profile});
  final UserProfile profile;

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  late final _name = TextEditingController(text: widget.profile.name);
  late final _email = TextEditingController(text: widget.profile.email);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    final email = _email.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter your name.');
      return;
    }
    if (email.isNotEmpty && !email.contains('@')) {
      setState(() => _error = 'That email address does not look right.');
      return;
    }
    Navigator.of(context).pop(UserProfile(name: name, email: email));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text('Edit profile', style: txt(17, weight: FontWeight.w600)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: fieldDecoration('Full name', fill: AppColors.inputFill),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: fieldDecoration('Email', fill: AppColors.inputFill),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: txt(12, color: AppColors.red)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
