import 'package:flutter/material.dart';

import '../app_state.dart';
import '../format.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'add_entry_screen.dart';
import 'budget_setup_screen.dart';
import 'category_detail_screen.dart';
import 'home_shell.dart';
import 'income_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final profile = state.profile!;
    final now = DateTime.now();
    final month = monthStart(now);
    final spent = state.spentIn(month);
    final byCategory = state.spendByCategory(month);
    final top = byCategory.take(3).toList();
    final recent = state.expenses.take(3).toList();
    final alerts = state.alerts(now);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.avatarBg,
                  shape: BoxShape.circle,
                ),
                child: Text(profile.initials,
                    style: txt(15,
                        weight: FontWeight.w700, color: AppColors.primary)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(longDate(now),
                        style: txt(12, color: AppColors.muted)),
                    const SizedBox(height: 2),
                    Text('Hi, ${profile.firstName}',
                        overflow: TextOverflow.ellipsis,
                        style: txt(17, weight: FontWeight.w600, spacing: -0.2)),
                  ],
                ),
              ),
              SquareIconButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Notifications',
                badge: alerts.isNotEmpty,
                onTap: () => showAlertsSheet(context, alerts),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _SpendCard(month: month, spent: spent),
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Top categories',
            action: 'See all',
            onAction: () => HomeShell.of(context)?.goTo(2),
          ),
          const SizedBox(height: 10),
          if (top.isEmpty)
            const EmptyHint(
              text: 'No spending yet this month.',
              icon: Icons.pie_chart_outline,
            )
          else
            Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(
                    child: i < top.length
                        ? _CategoryTile(
                            category: top[i].key,
                            amount: top[i].value,
                            share: spent == 0 ? 0.0 : top[i].value / spent,
                            month: month,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Recent expenses',
            action: 'See all',
            onAction: () => HomeShell.of(context)?.goTo(1),
          ),
          const SizedBox(height: 12),
          if (recent.isEmpty)
            const EmptyHint(text: 'No expenses yet. Tap + to add one.')
          else
            ListCard(
              children: [
                for (final e in recent)
                  TxRow(
                    icon: e.category.icon,
                    fg: e.category.fg,
                    bg: e.category.bg,
                    title: e.title,
                    subtitle:
                        '${e.category.name} · ${relativeLabel(e.date, now)}',
                    amount: state.fmt(-e.amountCents),
                    onTap: () => openAddEntry(context, expense: e),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _SpendCard extends StatelessWidget {
  const _SpendCard({required this.month, required this.spent});

  final DateTime month;
  final int spent;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final budget = state.monthlyBudget;
    final income = state.incomeIn(month);
    final used = budget > 0 ? spent / budget : 0.0;
    final over = budget > 0 && spent > budget;
    final monthName = monthNames[month.month - 1];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.dark,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Spent in $monthName',
                    style: txt(13, color: AppColors.darkMuted)),
              ),
              Pill(
                label: budget > 0
                    ? 'Budget ${state.fmt(budget, showCents: false)}'
                    : 'Set budget',
                fg: Colors.white,
                bg: Colors.white.withValues(alpha: 0.12),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const BudgetSetupScreen())),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(state.fmt(spent),
                style: txt(34,
                    weight: FontWeight.w700,
                    spacing: -0.8,
                    height: 40 / 34,
                    color: Colors.white)),
          ),
          const SizedBox(height: 16),
          ProgressBar(
            value: used,
            color: over ? AppColors.redBright : AppColors.darkBar,
            track: Colors.white.withValues(alpha: 0.14),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  budget > 0
                      ? '${(used * 100).round()}% of budget used'
                      : 'No monthly budget set',
                  style: txt(12, color: AppColors.darkMuted),
                ),
              ),
              if (budget > 0)
                Text(
                  over
                      ? '${state.fmt(spent - budget)} over'
                      : '${state.fmt(budget - spent)} left',
                  style: txt(12,
                      weight: FontWeight.w600,
                      color: over ? AppColors.redBright : Colors.white),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.12)),
          const SizedBox(height: 12),
          Row(
            children: [
              InkWell(
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const IncomeScreen())),
                borderRadius: BorderRadius.circular(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Income this month',
                        style: txt(11, color: AppColors.darkMuted)),
                    const SizedBox(height: 2),
                    Text(state.fmt(income),
                        style: txt(15,
                            weight: FontWeight.w600,
                            color: AppColors.greenBright)),
                  ],
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Kept', style: txt(11, color: AppColors.darkMuted)),
                  const SizedBox(height: 2),
                  Text(state.fmt(income - spent),
                      style: txt(15,
                          weight: FontWeight.w600,
                          color: income - spent < 0
                              ? AppColors.redBright
                              : Colors.white)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.amount,
    required this.share,
    required this.month,
  });

  final Category category;
  final int amount;
  final double share;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return AppCard(
      padding: const EdgeInsets.all(12),
      radius: 18,
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) =>
            CategoryDetailScreen(categoryId: category.id, month: month),
      )),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(
            icon: category.icon,
            fg: category.fg,
            bg: category.bg,
            size: 30,
            radius: 10,
            iconSize: 17,
          ),
          const SizedBox(height: 10),
          Text(category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: txt(11, color: AppColors.muted)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(state.fmt(amount),
                style: txt(14, weight: FontWeight.w600)),
          ),
          const SizedBox(height: 8),
          ProgressBar(value: share, color: category.accent, height: 4),
        ],
      ),
    );
  }
}

void showAlertsSheet(BuildContext context, List<String> alerts) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Notifications', style: txt(16, weight: FontWeight.w600)),
            const SizedBox(height: 12),
            if (alerts.isEmpty)
              Row(
                children: [
                  const IconBadge(
                    icon: Icons.check_circle_outline,
                    fg: AppColors.greenText,
                    bg: AppColors.greenSoft,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text("You're all caught up. Spending is on track.",
                        style: txt(13)),
                  ),
                ],
              )
            else
              for (final a in alerts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      const IconBadge(
                        icon: Icons.warning_amber_rounded,
                        fg: AppColors.redDeep,
                        bg: AppColors.redSoft,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(a, style: txt(13))),
                    ],
                  ),
                ),
          ],
        ),
      ),
    ),
  );
}
