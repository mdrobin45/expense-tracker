import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// First-run screen (not in the designs, but needed so the app knows
/// whose name to show and so "Sign out" has somewhere to go).
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  void _start() {
    final name = _name.text.trim();
    final email = _email.text.trim();
    if (email.isNotEmpty && !email.contains('@')) {
      setState(() => _error = 'That email address does not look right.');
      return;
    }
    AppScope.read(context).signIn(name: name, email: email);
  }

  Future<void> _continueWithGoogle() async {
    final state = AppScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await state.signInWithGoogle();
    } catch (e) {
      debugPrint('Google sign-in failed: $e');
      if (mounted) {
        setState(() => _error =
            "Couldn't sign in with Google. Check your connection and try again.");
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final hasData = state.expenses.isNotEmpty || state.incomes.isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          children: [
            const IconBadge(
              icon: Icons.account_balance_wallet_outlined,
              fg: AppColors.primary,
              bg: AppColors.avatarBg,
              size: 56,
              radius: 18,
              iconSize: 28,
            ),
            const SizedBox(height: 20),
            Text(hasData ? 'Welcome back' : 'Track every dollar',
                style: txt(28, weight: FontWeight.w700, spacing: -0.6)),
            const SizedBox(height: 8),
            Text(
              'Set a monthly budget, log expenses and income, and see where '
              'your money goes. Sign in with Google to back up your data '
              'automatically, or start on this phone only.',
              style: txt(14, color: AppColors.muted, height: 1.5),
            ),
            const SizedBox(height: 28),
            Text('Your name', style: txt(13, weight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              decoration: fieldDecoration('e.g. Garcia Alvarez'),
            ),
            const SizedBox(height: 16),
            Text('Email (optional)', style: txt(13, weight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setState(() => _error = null),
              decoration: fieldDecoration('you@example.com'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: txt(12, color: AppColors.red)),
            ],
            const SizedBox(height: 28),
            PrimaryButton(
              label: 'Get started',
              onPressed: _name.text.trim().isEmpty || _busy ? null : _start,
            ),
            if (state.backupAvailable) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  const Expanded(child: Divider(color: AppColors.divider)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('or', style: txt(12, color: AppColors.muted)),
                  ),
                  const Expanded(child: Divider(color: AppColors.divider)),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _continueWithGoogle,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.account_circle_outlined, size: 20),
                  label: const Text('Continue with Google'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    textStyle: txt(15, weight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
