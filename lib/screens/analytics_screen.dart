import 'package:flutter/material.dart';

import '../app_state.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/donut_chart.dart';
import 'category_detail_screen.dart';

/// "Monthly analysis" design.
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  DateTime _month = monthStart(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final isCurrent = isSameMonth(_month, DateTime.now());
    final byCat = state.spendByCategory(_month);
    final total = byCat.fold<int>(0, (s, e) => s + e.value);
    final trend = state.spendTrend(_month);
    final trendMonths = [for (var i = 5; i >= 0; i--) addMonths(_month, -i)];
    final prevMonth = addMonths(_month, -1);

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          PageTitle(
            title: 'Analytics',
            trailing: SquareIconButton(
              icon: Icons.ios_share,
              tooltip: 'Export report',
              onTap: () => copyToClipboard(
                context,
                state.exportCsv(month: _month),
                '${monthYear(_month)} report copied to clipboard as CSV',
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              children: [
                MonthArrow(
                  next: false,
                  size: 36,
                  filled: false,
                  onTap: () => setState(() => _month = addMonths(_month, -1)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(monthYear(_month),
                        style: txt(13, weight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 10),
                MonthArrow(
                  next: true,
                  size: 36,
                  filled: false,
                  onTap: isCurrent
                      ? null
                      : () => setState(() => _month = addMonths(_month, 1)),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
              children: [
                AppCard(
                  radius: 22,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text('Spending by category',
                                style: txt(15, weight: FontWeight.w600)),
                          ),
                          Pill(
                              label:
                                  '${byCat.length} ${byCat.length == 1 ? 'category' : 'categories'}'),
                        ],
                      ),
                      const SizedBox(height: 14),
                      DonutChart(
                        values: [for (final e in byCat) e.value],
                        colors: [for (final e in byCat) e.key.accent],
                        center: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Total spent',
                                style: txt(10, color: AppColors.muted)),
                            const SizedBox(height: 2),
                            Text(state.fmt(total, showCents: false),
                                style: txt(19,
                                    weight: FontWeight.w700, spacing: -0.4)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (byCat.isEmpty)
                        Text('No expenses in ${monthYear(_month)}.',
                            style: txt(13, color: AppColors.muted))
                      else
                        LayoutBuilder(
                          builder: (context, c) {
                            final w = (c.maxWidth - 14) / 2;
                            return Wrap(
                              spacing: 14,
                              runSpacing: 10,
                              children: [
                                for (final e in byCat)
                                  SizedBox(
                                    width: w,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => CategoryDetailScreen(
                                            categoryId: e.key.id,
                                            month: _month,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            margin:
                                                const EdgeInsets.only(top: 5),
                                            decoration: BoxDecoration(
                                              color: e.key.accent,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '${e.key.name} · '
                                                  '${(e.value / total * 100).round()}%',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: txt(12,
                                                      color: AppColors.muted),
                                                ),
                                                const SizedBox(height: 1),
                                                Text(state.fmt(e.value),
                                                    style: txt(13,
                                                        weight:
                                                            FontWeight.w600)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AppCard(
                  radius: 22,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text('Monthly trend',
                                style: txt(15, weight: FontWeight.w600)),
                          ),
                          ChangeLabel(
                            current: trend.last,
                            previous: trend[trend.length - 2],
                            previousName: monthNames[prevMonth.month - 1],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      MiniBarChart(
                        values: trend,
                        labels: [
                          for (final m in trendMonths) monthShort[m.month - 1]
                        ],
                        tooltips: [for (final v in trend) state.fmt(v)],
                        highlight: trend.length - 1,
                        color: AppColors.primary,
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
