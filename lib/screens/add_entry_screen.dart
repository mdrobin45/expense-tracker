import 'package:flutter/material.dart';

import '../app_state.dart';
import '../format.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';

enum EntryKind { expense, income }

/// Opens the add / edit screen as a full-screen dialog.
Future<void> openAddEntry(
  BuildContext context, {
  EntryKind kind = EntryKind.expense,
  Expense? expense,
  Income? income,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => AddEntryScreen(
        initialKind: income != null ? EntryKind.income : kind,
        expense: expense,
        income: income,
      ),
    ),
  );
}

/// "Add expense" and "Add income" screens from the designs, combined:
/// the segmented control switches between them.
class AddEntryScreen extends StatefulWidget {
  const AddEntryScreen({
    super.key,
    this.initialKind = EntryKind.expense,
    this.expense,
    this.income,
  });

  final EntryKind initialKind;
  final Expense? expense;
  final Income? income;

  @override
  State<AddEntryScreen> createState() => _AddEntryScreenState();
}

class _AddEntryScreenState extends State<AddEntryScreen> {
  late EntryKind _kind = widget.initialKind;
  late String _amount;
  late String _categoryId;
  late String _incomeTypeId;
  late DateTime _date;
  late bool _recurring;
  late final TextEditingController _note;

  bool get _editing => widget.expense != null || widget.income != null;
  bool get _isExpense => _kind == EntryKind.expense;

  @override
  void initState() {
    super.initState();
    final e = widget.expense;
    final i = widget.income;
    _amount = e != null
        ? centsToInput(e.amountCents)
        : i != null
            ? centsToInput(i.amountCents)
            : '0';
    _categoryId = e?.categoryId ?? 'food';
    _incomeTypeId = i?.typeId ?? 'salary';
    _date = e?.date ?? i?.date ?? DateTime.now();
    _recurring = i?.recurring ?? true;
    _note = TextEditingController(text: e?.title ?? i?.title ?? '');
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  int get _cents => parseCents(_amount) ?? 0;

  DateTime _resolvedDate() {
    final original = widget.expense?.date ?? widget.income?.date;
    if (original != null && isSameDay(original, _date)) return original;
    final now = DateTime.now();
    return DateTime(_date.year, _date.month, _date.day, now.hour, now.minute);
  }

  Future<void> _pickCategory() async {
    final options = _isExpense ? categories : incomeTypes;
    final selected = _isExpense ? _categoryId : _incomeTypeId;
    final id = await showOptionsSheet<String>(
      context,
      title: _isExpense ? 'Category' : 'Income type',
      options: [
        for (final c in options)
          SheetOption(
            value: c.id,
            label: c.name,
            leading: badgeFor(c.icon, c.fg, c.bg),
            selected: c.id == selected,
          ),
      ],
    );
    if (id == null) return;
    setState(() {
      if (_isExpense) {
        _categoryId = id;
      } else {
        _incomeTypeId = id;
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _save() {
    final state = AppScope.read(context);
    final cents = _cents;
    if (cents <= 0) return;
    final date = _resolvedDate();
    final note = _note.text.trim();
    String? alert;

    if (_isExpense) {
      final title = note.isEmpty ? categoryById(_categoryId).name : note;
      final month = monthStart(date);
      final before = state.spentIn(month);
      final existing = widget.expense;
      if (existing != null) {
        state.updateExpense(existing.copyWith(
          title: title,
          amountCents: cents,
          categoryId: _categoryId,
          date: date,
        ));
      } else {
        state.addExpense(Expense(
          id: state.newId(),
          title: title,
          amountCents: cents,
          categoryId: _categoryId,
          date: date,
        ));
      }
      final after = state.spentIn(month);
      final budget = state.monthlyBudget;
      if (state.alertAt80 && budget > 0) {
        final name = monthNames[month.month - 1];
        if (before < budget && after >= budget) {
          alert = "Heads up: you're now over $name's budget.";
        } else if (before < budget * 0.8 && after >= budget * 0.8) {
          alert = "Heads up: you've used ${(after / budget * 100).round()}% "
              "of $name's budget.";
        }
      }
    } else {
      final title = note.isEmpty ? incomeTypeById(_incomeTypeId).name : note;
      final existing = widget.income;
      if (existing != null) {
        state.updateIncome(existing.copyWith(
          title: title,
          amountCents: cents,
          typeId: _incomeTypeId,
          date: date,
          recurring: _recurring,
        ));
      } else {
        state.addIncome(Income(
          id: state.newId(),
          title: title,
          amountCents: cents,
          typeId: _incomeTypeId,
          date: date,
          recurring: _recurring,
        ));
      }
    }

    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    final msg = alert ??
        (_editing
            ? 'Changes saved'
            : '${_isExpense ? 'Expense' : 'Income'} of ${state.fmt(cents)} added');
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _delete() async {
    final ok = await confirmAction(
      context,
      title: 'Delete this entry?',
      message: 'It will be removed from your history.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final e = widget.expense;
    final i = widget.income;
    if (e != null) state.deleteExpense(e.id);
    if (i != null) state.deleteIncome(i.id);
    Navigator.of(context).pop();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: const Text('Entry deleted'),
      action: SnackBarAction(
        label: 'Undo',
        textColor: AppColors.greenBright,
        onPressed: () {
          if (e != null) state.addExpense(e);
          if (i != null) state.addIncome(i);
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final accent = _isExpense ? AppColors.primary : AppColors.green;
    final cat = _isExpense
        ? categoryById(_categoryId)
        : incomeTypeById(_incomeTypeId);

    final month = monthStart(_date);
    final budget = state.monthlyBudget;
    final usedPct =
        budget > 0 ? (state.spentIn(month) / budget * 100).round() : 0;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TopBar(
              title: _editing
                  ? (_isExpense ? 'Edit expense' : 'Edit income')
                  : 'New entry',
              leading: const BackButtonSquare(close: true),
              trailing: _editing
                  ? SquareIconButton(
                      icon: Icons.delete_outline,
                      tooltip: 'Delete',
                      fg: AppColors.red,
                      onTap: _delete,
                    )
                  : null,
            ),
            if (!_editing)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: _Segmented(
                  isExpense: _isExpense,
                  onChanged: (kind) => setState(() => _kind = kind),
                ),
              ),
            if (_isExpense && budget > 0 && !keyboardOpen)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: InfoBanner(
                  icon: Icons.pie_chart_outline,
                  text: "You've used $usedPct% of "
                      "${monthNames[month.month - 1]}'s budget",
                ),
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _isExpense ? 'Amount' : 'Amount received',
                              style: txt(13, color: AppColors.muted),
                            ),
                            const SizedBox(height: 6),
                            GestureDetector(
                              onTap: () => FocusScope.of(context).unfocus(),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '${_isExpense ? '' : '+'}${state.currency.symbol}'
                                  '${prettyKeypadAmount(_amount)}',
                                  style: txt(46,
                                      weight: FontWeight.w700,
                                      spacing: -1.2,
                                      height: 54 / 46,
                                      color: _isExpense
                                          ? AppColors.ink
                                          : AppColors.greenText),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              alignment: WrapAlignment.center,
                              children: [
                                SelectorChip(
                                  label: cat.name,
                                  dotColor: cat.accent,
                                  onTap: _pickCategory,
                                ),
                                SelectorChip(
                                  label: pickerDateLabel(_date, DateTime.now()),
                                  onTap: _pickDate,
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 310),
                              child: TextField(
                                controller: _note,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: fieldDecoration(_isExpense
                                    ? 'Add a note'
                                    : 'Source, e.g. Lopin Tech'),
                              ),
                            ),
                            if (!_isExpense) ...[
                              const SizedBox(height: 12),
                              CheckRow(
                                value: _recurring,
                                color: AppColors.green,
                                label: 'Repeats every month',
                                onChanged: (v) =>
                                    setState(() => _recurring = v),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (!keyboardOpen)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AmountKeypad(
                  onKey: (k) =>
                      setState(() => _amount = applyKeypadKey(_amount, k)),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: PrimaryButton(
                label: _editing
                    ? 'Save changes'
                    : (_isExpense ? 'Add expense' : 'Add income'),
                color: accent,
                onPressed: _cents > 0 ? _save : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({required this.isExpense, required this.onChanged});

  final bool isExpense;
  final ValueChanged<EntryKind> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget segment(String label, bool selected, EntryKind kind) {
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(kind),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: txt(13,
                  weight: FontWeight.w600,
                  color: selected ? AppColors.ink : AppColors.muted),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.segment,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          segment('Expense', isExpense, EntryKind.expense),
          const SizedBox(width: 6),
          segment('Income', !isExpense, EntryKind.income),
        ],
      ),
    );
  }
}
