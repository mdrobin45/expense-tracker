import 'package:flutter/material.dart';

import '../app_state.dart';
import '../format.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'add_entry_screen.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  DateTime _month = monthStart(DateTime.now());
  String? _filter; // category id, null = all
  bool _searching = false;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) _search.clear();
    });
  }

  void _delete(AppState state, Expense e) {
    state.deleteExpense(e.id);
    showSnack(context, 'Deleted ${e.title}',
        actionLabel: 'Undo', onAction: () => state.addExpense(e));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final now = DateTime.now();
    final query = _search.text.trim().toLowerCase();
    final list = state.expensesIn(_month, categoryId: _filter).where((e) {
      if (query.isEmpty) return true;
      return e.title.toLowerCase().contains(query) ||
          e.category.name.toLowerCase().contains(query);
    }).toList();
    final total = list.fold<int>(0, (s, e) => s + e.amountCents);
    final isCurrent = isSameMonth(_month, now);

    // Group by day, newest first (list is already sorted).
    final groups = <DateTime, List<Expense>>{};
    for (final e in list) {
      groups.putIfAbsent(dateOnly(e.date), () => []).add(e);
    }

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          PageTitle(
            title: 'Expenses',
            trailing: SquareIconButton(
              icon: _searching ? Icons.close : Icons.search,
              tooltip: _searching ? 'Close search' : 'Search expenses',
              onTap: _toggleSearch,
            ),
          ),
          if (_searching)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: TextField(
                controller: _search,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: fieldDecoration(
                  'Search by name or category',
                  prefixIcon: const Icon(Icons.search,
                      size: 20, color: AppColors.muted),
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, _searching ? 12 : 0, 20, 0),
            child: AppCard(
              radius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  MonthArrow(
                    next: false,
                    onTap: () =>
                        setState(() => _month = addMonths(_month, -1)),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '${monthYear(_month)} · ${list.length} '
                          '${list.length == 1 ? 'expense' : 'expenses'}',
                          style: txt(12, color: AppColors.muted),
                        ),
                        const SizedBox(height: 2),
                        Text(state.fmt(total),
                            style: txt(18,
                                weight: FontWeight.w700, spacing: -0.3)),
                      ],
                    ),
                  ),
                  MonthArrow(
                    next: true,
                    onTap: isCurrent
                        ? null
                        : () => setState(() => _month = addMonths(_month, 1)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                FilterPill(
                  label: 'All',
                  selected: _filter == null,
                  onTap: () => setState(() => _filter = null),
                ),
                for (final c in categories) ...[
                  const SizedBox(width: 6),
                  FilterPill(
                    label: c.shortName,
                    icon: c.icon,
                    selected: _filter == c.id,
                    onTap: () => setState(() => _filter = c.id),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: headerBottomGap),
          Expanded(
            child: list.isEmpty
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 100),
                    children: [
                      EmptyHint(
                        text: query.isNotEmpty
                            ? 'No expenses match "$query".'
                            : 'No expenses in ${monthYear(_month)}.',
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 100),
                    children: [
                      for (final entry in groups.entries) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(dayGroupLabel(entry.key, now),
                                  style: txt(12,
                                      weight: FontWeight.w600,
                                      color: AppColors.muted)),
                            ),
                            Text(
                              state.fmt(entry.value.fold<int>(
                                  0, (s, e) => s + e.amountCents)),
                              style: txt(12,
                                  weight: FontWeight.w600,
                                  color: AppColors.muted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ListCard(
                          children: [
                            for (final e in entry.value)
                              SwipeToDelete(
                                id: e.id,
                                onDelete: () => _delete(state, e),
                                child: TxRow(
                                  icon: e.category.icon,
                                  fg: e.category.fg,
                                  bg: e.category.bg,
                                  title: e.title,
                                  subtitle:
                                      '${e.category.name} · ${timeLabel(e.date)}',
                                  amount: state.fmt(-e.amountCents),
                                  onTap: () =>
                                      openAddEntry(context, expense: e),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 18),
                      ],
                      Text(
                        'Tip: swipe left on an expense to delete it.',
                        textAlign: TextAlign.center,
                        style: txt(11, color: AppColors.muted),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
