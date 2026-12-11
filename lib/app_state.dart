import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'format.dart';
import 'models.dart';

const defaultBudget = 250000; // $2,500.00
const defaultLimits = <String, int>{
  'food': 60000,
  'shopping': 50000,
  'transport': 35000,
  'bills': 45000,
  'subs': 28000,
  'other': 0, // 0 = no limit
};

/// All app data plus the calculations the screens need.
/// Everything is saved on the device with shared_preferences.
class AppState extends ChangeNotifier {
  AppState({SharedPreferences? prefs}) : _prefs = prefs;

  static const storageKey = 'expense_tracker.state.v1';
  static const backupKey = 'expense_tracker.backup.v1';

  SharedPreferences? _prefs;
  int _idCounter = 0;

  UserProfile? profile;
  final List<Expense> expenses = []; // newest first
  final List<Income> incomes = []; // newest first
  int monthlyBudget = defaultBudget;
  Map<String, int> categoryLimits = Map.of(defaultLimits);
  bool alertAt80 = true;
  bool cloudBackup = true;
  String? backupEmail;
  DateTime? lastBackup;
  String currencyCode = 'USD';

  /// Recurring incomes have been generated up to this moment.
  DateTime? recurringCheckedThrough;

  // ---------------------------------------------------------------- loading

  Future<void> load() async {
    _prefs ??= await SharedPreferences.getInstance();
    final raw = _prefs!.getString(storageKey);
    if (raw != null) {
      try {
        _fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (e) {
        debugPrint('Could not read saved data: $e');
      }
    }
    final now = DateTime.now();
    final added = _materializeRecurring(now);
    final backupDue = cloudBackup &&
        profile != null &&
        (lastBackup == null || now.difference(lastBackup!).inHours >= 24);
    if (backupDue) {
      await backUpNow();
    } else if (added) {
      _persist();
    }
    notifyListeners();
  }

  Map<String, dynamic> _toJson() => {
        'profile': profile?.toJson(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'incomes': incomes.map((e) => e.toJson()).toList(),
        'budget': monthlyBudget,
        'limits': categoryLimits,
        'alertAt80': alertAt80,
        'cloudBackup': cloudBackup,
        'backupEmail': backupEmail,
        'lastBackup': lastBackup?.toIso8601String(),
        'currency': currencyCode,
        'recurringChecked': recurringCheckedThrough?.toIso8601String(),
      };

  void _fromJson(Map<String, dynamic> j) {
    final p = j['profile'];
    profile = p == null ? null : UserProfile.fromJson(p as Map<String, dynamic>);
    expenses
      ..clear()
      ..addAll((j['expenses'] as List? ?? [])
          .map((e) => Expense.fromJson(e as Map<String, dynamic>)));
    incomes
      ..clear()
      ..addAll((j['incomes'] as List? ?? [])
          .map((e) => Income.fromJson(e as Map<String, dynamic>)));
    monthlyBudget = (j['budget'] as num?)?.toInt() ?? defaultBudget;
    final limits = j['limits'] as Map<String, dynamic>?;
    categoryLimits = Map.of(defaultLimits);
    limits?.forEach((k, v) => categoryLimits[k] = (v as num).toInt());
    alertAt80 = j['alertAt80'] as bool? ?? true;
    cloudBackup = j['cloudBackup'] as bool? ?? true;
    backupEmail = j['backupEmail'] as String?;
    lastBackup = DateTime.tryParse(j['lastBackup'] as String? ?? '');
    currencyCode = j['currency'] as String? ?? 'USD';
    recurringCheckedThrough =
        DateTime.tryParse(j['recurringChecked'] as String? ?? '');
    _sort();
  }

  void _persist() {
    _prefs?.setString(storageKey, jsonEncode(_toJson()));
  }

  void _sort() {
    expenses.sort((a, b) => b.date.compareTo(a.date));
    incomes.sort((a, b) => b.date.compareTo(a.date));
  }

  void _changed() {
    _sort();
    notifyListeners();
    _persist();
  }

  String newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${(_idCounter++).toRadixString(36)}';

  // ------------------------------------------------------------- formatting

  Currency get currency => currencies.firstWhere(
        (c) => c.code == currencyCode,
        orElse: () => currencies.first,
      );

  String fmt(int cents, {bool showCents = true}) =>
      money(cents, currency.symbol, showCents: showCents);

  // ---------------------------------------------------------------- queries

  List<Expense> expensesIn(DateTime month, {String? categoryId}) => expenses
      .where((e) =>
          isSameMonth(e.date, month) &&
          (categoryId == null || e.categoryId == categoryId))
      .toList();

  int spentIn(DateTime month, {String? categoryId}) => expensesIn(month,
          categoryId: categoryId)
      .fold(0, (sum, e) => sum + e.amountCents);

  List<Income> incomesIn(DateTime month) =>
      incomes.where((i) => isSameMonth(i.date, month)).toList();

  int incomeIn(DateTime month) =>
      incomesIn(month).fold(0, (sum, i) => sum + i.amountCents);

  /// Categories with spending this month, largest first.
  List<MapEntry<Category, int>> spendByCategory(DateTime month) {
    final totals = <String, int>{};
    for (final e in expensesIn(month)) {
      totals[e.categoryId] = (totals[e.categoryId] ?? 0) + e.amountCents;
    }
    return totals.entries
        .where((x) => x.value > 0)
        .map((x) => MapEntry(categoryById(x.key), x.value))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
  }

  /// Totals for the [count] months ending with [month] (oldest first).
  List<int> spendTrend(DateTime month, [int count = 6]) => [
        for (var i = count - 1; i >= 0; i--) spentIn(addMonths(month, -i)),
      ];

  List<int> incomeTrend(DateTime month, [int count = 6]) => [
        for (var i = count - 1; i >= 0; i--) incomeIn(addMonths(month, -i)),
      ];

  int get allocatedLimits =>
      categoryLimits.values.fold(0, (sum, v) => sum + (v > 0 ? v : 0));

  /// Budget warnings shown in the notifications sheet.
  List<String> alerts(DateTime now) {
    final month = monthStart(now);
    final monthName = monthNames[now.month - 1];
    final out = <String>[];
    final spent = spentIn(month);
    if (monthlyBudget > 0) {
      final pct = spent / monthlyBudget;
      if (pct >= 1) {
        out.add("You're ${fmt(spent - monthlyBudget)} over $monthName's budget.");
      } else if (alertAt80 && pct >= 0.8) {
        out.add("You've used ${(pct * 100).round()}% of $monthName's budget.");
      }
    }
    for (final c in categories) {
      final limit = categoryLimits[c.id] ?? 0;
      if (limit <= 0) continue;
      final pct = spentIn(month, categoryId: c.id) / limit;
      if (pct >= 1) {
        out.add('${c.name} is over its ${fmt(limit, showCents: false)} limit.');
      } else if (alertAt80 && pct >= 0.8) {
        out.add('${c.name} is at ${(pct * 100).round()}% of its limit.');
      }
    }
    return out;
  }

  String exportCsv({DateTime? month}) {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final b = StringBuffer('type,date,title,category,amount,currency\n');
    for (final e in expenses.reversed) {
      if (month != null && !isSameMonth(e.date, month)) continue;
      b.writeln([
        'expense',
        isoDate(e.date),
        esc(e.title),
        esc(e.category.name),
        (e.amountCents / 100).toStringAsFixed(2),
        currencyCode,
      ].join(','));
    }
    for (final i in incomes.reversed) {
      if (month != null && !isSameMonth(i.date, month)) continue;
      b.writeln([
        'income',
        isoDate(i.date),
        esc(i.title),
        esc(i.type.name),
        (i.amountCents / 100).toStringAsFixed(2),
        currencyCode,
      ].join(','));
    }
    return b.toString();
  }

  int recordCount({DateTime? month}) => month == null
      ? expenses.length + incomes.length
      : expensesIn(month).length + incomesIn(month).length;

  // -------------------------------------------------------------- mutations

  void addExpense(Expense e) {
    expenses.add(e);
    _changed();
  }

  void updateExpense(Expense e) {
    final i = expenses.indexWhere((x) => x.id == e.id);
    if (i < 0) return;
    expenses[i] = e;
    _changed();
  }

  void deleteExpense(String id) {
    expenses.removeWhere((x) => x.id == id);
    _changed();
  }

  void addIncome(Income income) {
    incomes.add(income.recurring && income.seriesId == null
        ? income.copyWith(seriesId: income.id)
        : income);
    _changed();
  }

  void updateIncome(Income income) {
    final i = incomes.indexWhere((x) => x.id == income.id);
    if (i < 0) return;
    final old = incomes[i];
    var updated = income;
    if (income.recurring && income.seriesId == null) {
      updated = income.copyWith(seriesId: income.id);
    }
    incomes[i] = updated;
    // Turning "repeats monthly" off stops the whole series.
    if (old.recurring && !income.recurring && old.seriesId != null) {
      for (var k = 0; k < incomes.length; k++) {
        if (incomes[k].seriesId == old.seriesId) {
          incomes[k] = incomes[k].copyWith(recurring: false);
        }
      }
    }
    _changed();
  }

  void deleteIncome(String id) {
    incomes.removeWhere((x) => x.id == id);
    _changed();
  }

  void saveBudget({
    required int budget,
    required Map<String, int> limits,
    required bool alert,
  }) {
    monthlyBudget = budget;
    categoryLimits = Map.of(limits);
    alertAt80 = alert;
    _changed();
  }

  void setAlertAt80(bool value) {
    alertAt80 = value;
    _changed();
  }

  void setCurrency(String code) {
    currencyCode = code;
    _changed();
  }

  void updateProfile({required String name, required String email}) {
    profile = UserProfile(name: name, email: email);
    _changed();
  }

  void setCloudBackup(bool value) {
    cloudBackup = value;
    _changed();
  }

  void setBackupEmail(String email) {
    backupEmail = email;
    _changed();
  }

  /// Saves a snapshot of all data. There is no server in this app, so the
  /// snapshot is kept on the device; swap this for a real upload when a
  /// backend exists.
  Future<void> backUpNow() async {
    lastBackup = DateTime.now();
    await _prefs?.setString(backupKey, jsonEncode(_toJson()));
    _changed();
  }

  void signIn({
    required String name,
    required String email,
    required bool sampleData,
  }) {
    profile = UserProfile(name: name, email: email);
    if (email.isNotEmpty) backupEmail ??= email;
    final now = DateTime.now();
    if (sampleData && expenses.isEmpty && incomes.isEmpty) _seed(now);
    _materializeRecurring(now);
    _changed();
  }

  /// Signs out but keeps the data on this device.
  void signOut() {
    profile = null;
    _changed();
  }

  /// Removes every record and setting.
  Future<void> deleteAccount() async {
    profile = null;
    expenses.clear();
    incomes.clear();
    monthlyBudget = defaultBudget;
    categoryLimits = Map.of(defaultLimits);
    alertAt80 = true;
    cloudBackup = true;
    backupEmail = null;
    lastBackup = null;
    currencyCode = 'USD';
    recurringCheckedThrough = null;
    await _prefs?.remove(backupKey);
    await _prefs?.remove(storageKey);
    notifyListeners();
  }

  // -------------------------------------------------------- recurring income

  /// Adds the monthly copies of recurring incomes that have come due since
  /// the last check. Returns true if anything was added.
  bool _materializeRecurring(DateTime now) {
    final from = recurringCheckedThrough;
    final latest = <String, Income>{};
    for (final i in incomes) {
      final sid = i.seriesId;
      if (!i.recurring || sid == null) continue;
      final cur = latest[sid];
      if (cur == null || i.date.isAfter(cur.date)) latest[sid] = i;
    }
    var added = false;
    for (final last in latest.values) {
      for (var k = 1; k <= 36; k++) {
        final next = addMonths(last.date, k);
        if (next.isAfter(now)) break;
        if (from != null && !next.isAfter(from)) continue;
        incomes.add(last.copyWith(id: newId(), date: next));
        added = true;
      }
    }
    recurringCheckedThrough = now;
    if (added) _sort();
    return added;
  }

  // ------------------------------------------------------------ sample data

  void _seed(DateTime now) {
    const factors = [1.0, 1.06, 1.12, 0.97, 1.18, 0.92];
    final today = dateOnly(now);
    final yesterday = today.subtract(const Duration(days: 1));
    for (var k = 5; k >= 0; k--) {
      final m = addMonths(monthStart(now), -k);
      for (final t in _templates) {
        final date = DateTime(
            m.year, m.month, math.min(t.day, daysInMonth(m)), t.hour, t.minute);
        if (k == 0 && !dateOnly(date).isBefore(yesterday)) continue;
        expenses.add(Expense(
          id: newId(),
          title: t.title,
          amountCents: (t.cents * factors[k]).round(),
          categoryId: t.category,
          date: date,
        ));
      }
    }
    DateTime at(DateTime d, int h, int min) =>
        DateTime(d.year, d.month, d.day, h, min);
    expenses.addAll([
      Expense(
          id: newId(),
          title: 'Blue Bottle Coffee',
          amountCents: 850,
          categoryId: 'food',
          date: at(today, 9, 10)),
      Expense(
          id: newId(),
          title: 'Ride to office',
          amountCents: 1420,
          categoryId: 'transport',
          date: at(today, 8, 35)),
      Expense(
          id: newId(),
          title: 'Zara — Winter jacket',
          amountCents: 12900,
          categoryId: 'shopping',
          date: at(yesterday, 17, 20)),
      Expense(
          id: newId(),
          title: 'Spotify Premium',
          amountCents: 999,
          categoryId: 'subs',
          date: at(yesterday, 6, 0)),
    ]);

    const salarySeries = 'series-salary';
    const affiliateSeries = 'series-affiliate';
    const affiliate = [12745, 11020, 13400, 9850, 12210, 10075];
    for (var k = 5; k >= 0; k--) {
      final m = addMonths(monthStart(now), -k);
      void add(String title, int cents, String type, int day,
          {String? series}) {
        final date = DateTime(m.year, m.month, math.min(day, daysInMonth(m)));
        if (date.isAfter(now)) return;
        incomes.add(Income(
          id: newId(),
          title: title,
          amountCents: cents,
          typeId: type,
          date: date,
          recurring: series != null,
          seriesId: series,
        ));
      }

      add('Salary — Lopin Tech', k == 0 ? 320000 : 310000, 'salary', 1,
          series: salarySeries);
      add('Affiliate payout', affiliate[k], 'other', 9,
          series: affiliateSeries);
      if (m.month % 3 == 0) add('Dividends', 22255, 'investments', 8);
      if (k == 0 || k == 3) add('Freelance project', 65000, 'freelance', 6);
    }
    recurringCheckedThrough = now;
    _sort();
  }
}

class _Template {
  const _Template(
      this.title, this.category, this.cents, this.day, this.hour, this.minute);
  final String title;
  final String category;
  final int cents;
  final int day;
  final int hour;
  final int minute;
}

const _templates = <_Template>[
  _Template('Internet', 'bills', 6500, 3, 7, 0),
  _Template('Metro card', 'transport', 6000, 2, 8, 10),
  _Template('Lunch — Sweetgreen', 'food', 1875, 4, 12, 40),
  _Template('Weekly groceries', 'food', 9620, 6, 18, 20),
  _Template('Electricity bill', 'bills', 12000, 8, 7, 0),
  _Template("Dinner — Nonna's", 'food', 6440, 8, 20, 15),
  _Template('Bookstore', 'shopping', 3299, 11, 16, 0),
  _Template('Fuel', 'transport', 5480, 12, 17, 45),
  _Template('Haircut', 'other', 3500, 13, 11, 0),
  _Template('Coffee & pastry', 'food', 1240, 14, 9, 5),
  _Template('Phone plan', 'bills', 4600, 15, 7, 0),
  _Template('Netflix', 'subs', 1549, 16, 6, 0),
  _Template('New sneakers', 'shopping', 8900, 18, 14, 20),
  _Template('Farmers market', 'food', 4310, 20, 10, 30),
  _Template('Cloud storage', 'subs', 299, 21, 6, 0),
  _Template('Taxi home', 'transport', 2340, 24, 23, 10),
  _Template('Gift for Mom', 'other', 4500, 27, 15, 0),
];

/// Makes [AppState] available to the widget tree and rebuilds dependants
/// whenever it changes.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  /// Use in build methods: rebuilds when the state changes.
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Use in callbacks and initState: does not subscribe to changes.
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
