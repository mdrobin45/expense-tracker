import 'package:flutter/material.dart';

import '../app_state.dart';
import '../format.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'income_screen.dart';

/// "Budget setup" design. Changes are kept locally until "Save budget".
class BudgetSetupScreen extends StatefulWidget {
  const BudgetSetupScreen({super.key});

  @override
  State<BudgetSetupScreen> createState() => _BudgetSetupScreenState();
}

class _BudgetSetupScreenState extends State<BudgetSetupScreen> {
  late final TextEditingController _budget;
  final _budgetFocus = FocusNode();
  late Map<String, int> _limits;
  late bool _alert;

  @override
  void initState() {
    super.initState();
    final state = AppScope.read(context);
    _budget = TextEditingController(
      text: state.monthlyBudget > 0 ? centsToInput(state.monthlyBudget) : '',
    );
    _limits = Map.of(state.categoryLimits);
    _alert = state.alertAt80;
  }

  @override
  void dispose() {
    _budget.dispose();
    _budgetFocus.dispose();
    super.dispose();
  }

  Future<void> _editLimit(Category c) async {
    final state = AppScope.read(context);
    final cents = await promptAmount(
      context,
      title: '${c.name} limit',
      initialCents: _limits[c.id] ?? 0,
      symbol: state.currency.symbol,
      helper: 'Leave empty or 0 for no limit.',
    );
    if (cents == null) return;
    setState(() => _limits[c.id] = cents);
  }

  void _save() {
    final state = AppScope.read(context);
    final budget = parseCents(_budget.text) ?? 0;
    state.saveBudget(budget: budget, limits: _limits, alert: _alert);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(budget > 0
          ? 'Budget saved: ${state.fmt(budget)} a month'
          : 'Monthly budget turned off'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final now = DateTime.now();
    final month = monthStart(now);
    final spent = state.spentIn(month);
    final budget = parseCents(_budget.text) ?? 0;
    final allocated =
        _limits.values.fold<int>(0, (s, v) => s + (v > 0 ? v : 0));
    final overAllocated = budget > 0 && allocated > budget;
    final white25 = Colors.white.withValues(alpha: 0.25);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const TopBar(
              title: 'Monthly budget',
              leading: BackButtonSquare(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.dark,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Budget for ${monthNames[now.month - 1]}',
                            style: txt(13, color: AppColors.darkMuted)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _budget,
                                focusNode: _budgetFocus,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                inputFormatters: amountInputFormatters,
                                onChanged: (_) => setState(() {}),
                                cursorColor: Colors.white,
                                style: txt(32,
                                    weight: FontWeight.w700,
                                    spacing: -0.8,
                                    color: Colors.white),
                                decoration: InputDecoration(
                                  isDense: true,
                                  prefixText: state.currency.symbol,
                                  prefixStyle: txt(32,
                                      weight: FontWeight.w700,
                                      color: Colors.white),
                                  hintText: '0',
                                  hintStyle: txt(32,
                                      weight: FontWeight.w700,
                                      color: white25),
                                  contentPadding:
                                      const EdgeInsets.only(bottom: 8),
                                  border: UnderlineInputBorder(
                                      borderSide: BorderSide(color: white25)),
                                  enabledBorder: UnderlineInputBorder(
                                      borderSide: BorderSide(color: white25)),
                                  focusedBorder: const UnderlineInputBorder(
                                      borderSide:
                                          BorderSide(color: Colors.white)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SquareIconButton(
                              icon: Icons.edit_outlined,
                              tooltip: 'Edit budget amount',
                              size: 36,
                              radius: 12,
                              iconSize: 18,
                              bordered: false,
                              bg: Colors.white.withValues(alpha: 0.12),
                              fg: Colors.white,
                              onTap: () => _budgetFocus.requestFocus(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Resets on the 1st · ${state.fmt(spent)} spent so far',
                          style: txt(12, color: AppColors.darkMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppCard(
                    radius: 18,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const IncomeScreen())),
                    child: Row(
                      children: [
                        const IconBadge(
                          icon: Icons.payments_outlined,
                          fg: AppColors.greenText,
                          bg: AppColors.greenSoft,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Monthly income',
                                  style: txt(12, color: AppColors.muted)),
                              const SizedBox(height: 2),
                              Text(state.fmt(state.incomeIn(month)),
                                  style: txt(15, weight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right,
                            color: AppColors.muted, size: 20),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SectionHeader(
                    title: 'Category limits',
                    trailing: Text(
                      '${state.fmt(allocated, showCents: false)} allocated',
                      style: txt(12,
                          color:
                              overAllocated ? AppColors.red : AppColors.muted),
                    ),
                  ),
                  const SizedBox(height: 10),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    child: Column(
                      children: [
                        for (final c in categories)
                          _LimitRow(
                            category: c,
                            spent: state.spentIn(month, categoryId: c.id),
                            limit: _limits[c.id] ?? 0,
                            onTap: () => _editLimit(c),
                          ),
                      ],
                    ),
                  ),
                  if (overAllocated) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Category limits add up to more than your monthly budget.',
                      style: txt(12, color: AppColors.red),
                    ),
                  ],
                  const SizedBox(height: 16),
                  AppCard(
                    radius: 18,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Alert me at 80%',
                                  style: txt(14, weight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text('Get a nudge before you overspend',
                                  style: txt(12, color: AppColors.muted)),
                            ],
                          ),
                        ),
                        PillSwitch(
                          value: _alert,
                          label: 'Alert me at 80 percent of budget',
                          onChanged: (v) => setState(() => _alert = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: PrimaryButton(label: 'Save budget', onPressed: _save),
            ),
          ],
        ),
      ),
    );
  }
}

class _LimitRow extends StatelessWidget {
  const _LimitRow({
    required this.category,
    required this.spent,
    required this.limit,
    required this.onTap,
  });

  final Category category;
  final int spent;
  final int limit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Row(
              children: [
                IconBadge(
                    icon: category.icon,
                    fg: category.fg,
                    bg: category.bg,
                    size: 28,
                    radius: 9,
                    iconSize: 15),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(category.name,
                      style: txt(13, weight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis),
                ),
                Text.rich(
                  TextSpan(
                    style: txt(13, color: AppColors.muted),
                    children: [
                      TextSpan(
                          text: '${state.fmt(spent, showCents: false)} of '),
                      TextSpan(
                        text: limit > 0
                            ? state.fmt(limit, showCents: false)
                            : 'no limit',
                        style: txt(13,
                            weight: FontWeight.w600, color: AppColors.ink),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.edit_outlined,
                    size: 14, color: AppColors.muted),
              ],
            ),
            const SizedBox(height: 8),
            ProgressBar(
              value: limit > 0 ? spent / limit : 0.0,
              color: limit > 0 && spent > limit
                  ? AppColors.red
                  : category.accent,
              height: 6,
            ),
          ],
        ),
      ),
    );
  }
}
