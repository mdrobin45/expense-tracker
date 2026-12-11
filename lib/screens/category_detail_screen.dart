import 'package:flutter/material.dart';

import '../app_state.dart';
import '../format.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'add_entry_screen.dart';
import 'budget_setup_screen.dart';

class CategoryDetailScreen extends StatelessWidget {
  const CategoryDetailScreen({
    super.key,
    required this.categoryId,
    required this.month,
  });

  final String categoryId;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final cat = categoryById(categoryId);
    final list = state.expensesIn(month, categoryId: categoryId);
    final spent = list.fold<int>(0, (s, e) => s + e.amountCents);
    final totalSpent = state.spentIn(month);
    final share = totalSpent == 0 ? 0 : (spent / totalSpent * 100).round();
    final limit = state.categoryLimits[categoryId] ?? 0;
    final now = DateTime.now();

    // Weekly buckets: 1–7, 8–14, 15–21, 22–end.
    final weeks = [0, 0, 0, 0];
    for (final e in list) {
      final d = e.date.day;
      weeks[d <= 7 ? 0 : d <= 14 ? 1 : d <= 21 ? 2 : 3] += e.amountCents;
    }
    final lastDay = daysInMonth(month);
    final today = now.day;
    final highlight = isSameMonth(month, now)
        ? (today <= 7 ? 0 : today <= 14 ? 1 : today <= 21 ? 2 : 3)
        : 3;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TopBar(
              title: cat.name,
              leading: const BackButtonSquare(),
              trailing: SquareIconButton(
                icon: Icons.edit_outlined,
                tooltip: 'Edit category budget',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const BudgetSetupScreen())),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  AppCard(
                    radius: 22,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            IconBadge(
                              icon: cat.icon,
                              fg: cat.fg,
                              bg: cat.bg,
                              size: 44,
                              radius: 14,
                              iconSize: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${monthYear(month)} · ${list.length} '
                                    '${list.length == 1 ? 'expense' : 'expenses'}',
                                    style: txt(12, color: AppColors.muted),
                                  ),
                                  const SizedBox(height: 2),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(state.fmt(spent),
                                        style: txt(26,
                                            weight: FontWeight.w700,
                                            spacing: -0.6)),
                                  ),
                                ],
                              ),
                            ),
                            Pill(label: '$share% of spend'),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (limit > 0) ...[
                          ProgressBar(
                            value: spent / limit,
                            color: spent > limit ? AppColors.red : cat.accent,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${(spent / limit * 100).round()}% of the '
                                  '${state.fmt(limit)} category budget',
                                  style: txt(12, color: AppColors.muted),
                                ),
                              ),
                              Text(
                                spent > limit
                                    ? '${state.fmt(spent - limit)} over'
                                    : '${state.fmt(limit - spent)} left',
                                style: txt(12,
                                    weight: FontWeight.w600,
                                    color: spent > limit
                                        ? AppColors.red
                                        : AppColors.ink),
                              ),
                            ],
                          ),
                        ] else
                          Text(
                            'No limit set for this category. '
                            'Tap the pencil to add one.',
                            style: txt(12, color: AppColors.muted),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppCard(
                    radius: 22,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text('By week',
                                  style: txt(15, weight: FontWeight.w600)),
                            ),
                            Text(
                              'Avg ${state.fmt((spent / 4).round(), showCents: false)} / week',
                              style: txt(12, color: AppColors.muted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        MiniBarChart(
                          values: weeks,
                          labels: ['1–7', '8–14', '15–21', '22–$lastDay'],
                          tooltips: [for (final w in weeks) state.fmt(w)],
                          highlight: highlight,
                          color: cat.accent,
                          height: 90,
                          barWidth: 48,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const SectionHeader(title: 'Expenses'),
                  const SizedBox(height: 10),
                  if (list.isEmpty)
                    EmptyHint(text: 'No ${cat.name} expenses this month.')
                  else
                    ListCard(
                      children: [
                        for (final e in list)
                          TxRow(
                            title: e.title,
                            subtitle: isSameDay(e.date, now)
                                ? 'Today · ${timeLabel(e.date)}'
                                : '${weekdayShort[e.date.weekday - 1]}, '
                                    '${shortDate(e.date)} · ${timeLabel(e.date)}',
                            amount: state.fmt(-e.amountCents),
                            onTap: () => openAddEntry(context, expense: e),
                          ),
                      ],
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
