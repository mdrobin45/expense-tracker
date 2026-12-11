import 'package:flutter/material.dart';

import '../app_state.dart';
import '../format.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'add_entry_screen.dart';

class IncomeScreen extends StatelessWidget {
  const IncomeScreen({super.key});

  void _add(BuildContext context) =>
      openAddEntry(context, kind: EntryKind.income);

  void _delete(BuildContext context, AppState state, Income i) {
    state.deleteIncome(i.id);
    showSnack(context, 'Deleted ${i.title}',
        actionLabel: 'Undo', onAction: () => state.addIncome(i));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final now = DateTime.now();
    final month = monthStart(now);
    final list = state.incomesIn(month);
    final income = state.incomeIn(month);
    final spent = state.spentIn(month);
    final trend = state.incomeTrend(month);
    final prev = addMonths(month, -1);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TopBar(
              title: 'Income',
              leading: const BackButtonSquare(),
              trailing: SquareIconButton(
                icon: Icons.add,
                tooltip: 'Add income',
                bg: AppColors.green,
                fg: Colors.white,
                bordered: false,
                onTap: () => _add(context),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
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
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                  'Income in ${monthNames[month.month - 1]}',
                                  style: txt(13, color: AppColors.darkMuted)),
                            ),
                            Pill(
                              label:
                                  '${list.length} ${list.length == 1 ? 'source' : 'sources'}',
                              fg: Colors.white,
                              bg: Colors.white.withValues(alpha: 0.12),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(state.fmt(income),
                              style: txt(34,
                                  weight: FontWeight.w700,
                                  spacing: -0.8,
                                  height: 40 / 34,
                                  color: AppColors.greenBright)),
                        ),
                        const SizedBox(height: 16),
                        ProgressBar(
                          value: income == 0 ? 0.0 : spent / income,
                          color: AppColors.darkBar,
                          track: Colors.white.withValues(alpha: 0.14),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                income == 0
                                    ? 'Spent ${state.fmt(spent)}'
                                    : '${(spent / income * 100).round()}% spent · ${state.fmt(spent)}',
                                style: txt(12, color: AppColors.darkMuted),
                              ),
                            ),
                            Text(
                              '${state.fmt(income - spent)} kept',
                              style: txt(12,
                                  weight: FontWeight.w600,
                                  color: income - spent < 0
                                      ? AppColors.redBright
                                      : Colors.white),
                            ),
                          ],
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
                              child: Text('Monthly income',
                                  style: txt(15, weight: FontWeight.w600)),
                            ),
                            ChangeLabel(
                              current: trend.last,
                              previous: trend[trend.length - 2],
                              previousName: monthNames[prev.month - 1],
                              higherIsGood: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        MiniBarChart(
                          values: trend,
                          labels: [
                            for (var i = 5; i >= 0; i--)
                              monthShort[addMonths(month, -i).month - 1],
                          ],
                          tooltips: [for (final v in trend) state.fmt(v)],
                          highlight: trend.length - 1,
                          color: AppColors.green,
                          height: 96,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SectionHeader(
                    title: 'Sources',
                    action: 'Add income',
                    onAction: () => _add(context),
                  ),
                  const SizedBox(height: 10),
                  if (list.isEmpty)
                    const EmptyHint(
                      text: 'No income recorded this month yet.',
                      icon: Icons.payments_outlined,
                    )
                  else
                    ListCard(
                      children: [
                        for (final i in list)
                          SwipeToDelete(
                            id: i.id,
                            onDelete: () => _delete(context, state, i),
                            child: TxRow(
                              icon: i.type.icon,
                              fg: i.type.fg,
                              bg: i.type.bg,
                              title: i.title,
                              subtitle:
                                  '${shortDate(i.date)} · ${i.recurring ? 'Monthly' : 'One-off'}',
                              amount: '+${state.fmt(i.amountCents)}',
                              amountColor: AppColors.greenText,
                              onTap: () => openAddEntry(context, income: i),
                            ),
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
