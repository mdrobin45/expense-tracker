import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cloud_backup.dart';
import 'format.dart';
import 'models.dart';

/// No budget until the user sets one.
const defaultBudget = 0;

/// 0 means "no limit".
const defaultLimits = <String, int>{
  'food': 0,
  'shopping': 0,
  'transport': 0,
  'bills': 0,
  'subs': 0,
  'other': 0,
};

/// All app data plus the calculations the screens need.
///
/// Data is saved on the device with shared_preferences, so the app works
/// offline. When a Google account is connected and automatic backup is on,
/// every new record and change is also written to Firebase straight away.
class AppState extends ChangeNotifier {
  AppState({SharedPreferences? prefs, this.cloud}) : _prefs = prefs;

  static const storageKey = 'expense_tracker.state.v1';

  /// Firebase backup, or null when this build has no Firebase configuration.
  final CloudBackup? cloud;

  SharedPreferences? _prefs;
  int _idCounter = 0;
  Timer? _snapshotTimer;

  UserProfile? profile;
  final List<Expense> expenses = []; // newest first
  final List<Income> incomes = []; // newest first
  int monthlyBudget = defaultBudget;
  Map<String, int> categoryLimits = Map.of(defaultLimits);

  /// Categories the user made. Mirrored into [CategoryRegistry] so the rest
  /// of the app can look them up by id without a BuildContext.
  final List<CustomCategory> customCategories = [];
  bool alertAt80 = true;
  bool autoBackup = true;
  DateTime? lastBackup;
  String currencyCode = 'USD';

  /// Recurring incomes have been generated up to this moment.
  DateTime? recurringCheckedThrough;

  // ---------------------------------------------------------------- loading

  Future<void> load() async {
    // The registry is global, so clear anything a previous AppState left.
    _setCustomCategories(const []);
    _prefs ??= await SharedPreferences.getInstance();
    final raw = _prefs!.getString(storageKey);
    if (raw != null) {
      try {
        _fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (e) {
        debugPrint('Could not read saved data: $e');
      }
    }
    final added = _materializeRecurring(DateTime.now());
    if (added.isNotEmpty) {
      _persist();
      for (final i in added) {
        _push((c) => c.putRecord('incomes', i.id, i.toJson()));
      }
    }
    notifyListeners();
  }

  /// Profile, budget and preferences: what goes in the cloud settings doc.
  Map<String, dynamic> _settingsJson() => {
        'profile': profile?.toJson(),
        'budget': monthlyBudget,
        'limits': categoryLimits,
        'customCategories': [for (final c in customCategories) c.toJson()],
        'alertAt80': alertAt80,
        'currency': currencyCode,
        'recurringChecked': recurringCheckedThrough?.toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      };

  Map<String, dynamic> _toJson() => {
        ..._settingsJson(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
        'incomes': incomes.map((e) => e.toJson()).toList(),
        'autoBackup': autoBackup,
        'lastBackup': lastBackup?.toIso8601String(),
      };

  void _applySettings(Map<String, dynamic> j) {
    monthlyBudget = (j['budget'] as num?)?.toInt() ?? defaultBudget;
    final limits = j['limits'] as Map<String, dynamic>?;
    categoryLimits = Map.of(defaultLimits);
    limits?.forEach((k, v) => categoryLimits[k] = (v as num).toInt());
    alertAt80 = j['alertAt80'] as bool? ?? true;
    currencyCode = j['currency'] as String? ?? 'USD';
    _setCustomCategories(_parseCustomCategories(j));
  }

  List<CustomCategory> _parseCustomCategories(Map<String, dynamic> j) {
    final out = <CustomCategory>[];
    for (final c in j['customCategories'] as List? ?? const []) {
      try {
        out.add(CustomCategory.fromJson(c as Map<String, dynamic>));
      } catch (e) {
        debugPrint('Skipped a custom category: $e');
      }
    }
    return out;
  }

  void _setCustomCategories(List<CustomCategory> list) {
    customCategories
      ..clear()
      ..addAll(list);
    CategoryRegistry.apply(customCategories);
  }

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
    _applySettings(j);
    // "cloudBackup" is the old name of the setting.
    autoBackup = j['autoBackup'] as bool? ?? j['cloudBackup'] as bool? ?? true;
    lastBackup = DateTime.tryParse(j['lastBackup'] as String? ?? '');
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

  // ----------------------------------------------------------------- backup

  /// True when this build can back up to Firebase.
  bool get backupAvailable => cloud != null;

  /// Email of the connected Google account, or null.
  String? get backupEmail => cloud?.account?.email;

  bool get backupConnected => cloud?.account != null;

  bool get _syncing => autoBackup && backupConnected;

  /// Sends one change to the cloud straight away, if backup is on.
  /// Firestore queues writes while offline and sends them later.
  void _push(Future<void> Function(CloudBackup c) write) {
    final c = cloud;
    if (c == null || !_syncing) return;
    write(c).then(
      (_) => _backedUp(),
      onError: (Object e) => debugPrint('Backup failed: $e'),
    );
    _scheduleSnapshot();
  }

  void _pushSettings() => _push((c) => c.putSettings(_settingsJson()));

  /// Refreshes the JSON file in Cloud Storage a few seconds after the last
  /// change, so a burst of edits uploads it once.
  void _scheduleSnapshot() {
    _snapshotTimer?.cancel();
    _snapshotTimer = Timer(const Duration(seconds: 3), () {
      final c = cloud;
      if (c == null || !_syncing) return;
      c.uploadSnapshot(jsonEncode(_toJson())).catchError(
          (Object e) => debugPrint('Snapshot upload failed: $e'));
    });
  }

  void _backedUp() {
    lastBackup = DateTime.now();
    _persist();
    notifyListeners();
  }

  /// Makes the cloud match this device: used when backup is switched on or
  /// an account is connected, so changes made while it was off are included.
  Future<void> _fullSync() async {
    final c = cloud;
    if (c == null || !_syncing) return;
    await c.replaceAll(
      settings: _settingsJson(),
      expenses: {for (final e in expenses) e.id: e.toJson()},
      incomes: {for (final i in incomes) i.id: i.toJson()},
    );
    await c.uploadSnapshot(jsonEncode(_toJson()));
    _backedUp();
  }

  /// Adds records from the cloud that aren't on this device. When the device
  /// has no records yet (new phone), settings and profile come from the
  /// cloud too.
  Future<void> _mergeFromCloud(CloudBackup c) async {
    final data = await c.fetch();
    final hadLocalData = expenses.isNotEmpty || incomes.isNotEmpty;

    final expenseIds = {for (final e in expenses) e.id};
    for (final j in data.expenses) {
      try {
        final e = Expense.fromJson(j);
        if (expenseIds.add(e.id)) expenses.add(e);
      } catch (e) {
        debugPrint('Skipped a cloud expense: $e');
      }
    }
    final incomeIds = {for (final i in incomes) i.id};
    for (final j in data.incomes) {
      try {
        final i = Income.fromJson(j);
        if (incomeIds.add(i.id)) incomes.add(i);
      } catch (e) {
        debugPrint('Skipped a cloud income: $e');
      }
    }

    final s = data.settings;
    if (s != null) {
      if (!hadLocalData) _applySettings(s);
      // Categories merge by id even when this device already has records:
      // dropping one would leave its transactions pointing at nothing.
      final known = {for (final c in customCategories) c.id};
      for (final c in _parseCustomCategories(s)) {
        if (known.add(c.id)) customCategories.add(c);
      }
      CategoryRegistry.apply(customCategories);
      final p = s['profile'];
      if (profile == null && p is Map<String, dynamic>) {
        profile = UserProfile.fromJson(p);
      }
      // Fill in recurring income for the months since the cloud last did.
      final cloudChecked =
          DateTime.tryParse(s['recurringChecked'] as String? ?? '');
      final localChecked = recurringCheckedThrough;
      if (cloudChecked != null &&
          (localChecked == null || cloudChecked.isBefore(localChecked))) {
        recurringCheckedThrough = cloudChecked;
      }
    }
    _materializeRecurring(DateTime.now());
  }

  /// Opens the Google account picker and connects that account for backup.
  /// Restores any backed-up records, then backs up this device's data.
  /// Returns false if the user cancelled.
  Future<bool> connectBackup({bool chooseAccount = false}) async {
    final c = cloud;
    if (c == null) throw StateError('Backup is not set up in this build.');
    final account = await c.connect(chooseAccount: chooseAccount);
    if (account == null) return false;
    await _mergeFromCloud(c);
    _changed();
    await _fullSync();
    notifyListeners();
    return true;
  }

  void setAutoBackup(bool value) {
    autoBackup = value;
    _changed();
    if (value) {
      _fullSync().catchError((Object e) => debugPrint('Backup failed: $e'));
    }
  }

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

  /// Expenses and incomes together, newest first.
  List<TransactionItem> recentTransactions([int count = 5]) {
    final all = <TransactionItem>[
      for (final e in expenses) TransactionItem.expense(e),
      for (final i in incomes) TransactionItem.income(i),
    ]..sort((a, b) => b.date.compareTo(a.date));
    return all.take(count).toList();
  }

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
    _push((c) => c.putRecord('expenses', e.id, e.toJson()));
  }

  void updateExpense(Expense e) {
    final i = expenses.indexWhere((x) => x.id == e.id);
    if (i < 0) return;
    expenses[i] = e;
    _changed();
    _push((c) => c.putRecord('expenses', e.id, e.toJson()));
  }

  void deleteExpense(String id) {
    expenses.removeWhere((x) => x.id == id);
    _changed();
    _push((c) => c.deleteRecord('expenses', id));
  }

  void addIncome(Income income) {
    final stored = income.recurring && income.seriesId == null
        ? income.copyWith(seriesId: income.id)
        : income;
    incomes.add(stored);
    _changed();
    _push((c) => c.putRecord('incomes', stored.id, stored.toJson()));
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
    final changed = <Income>[updated];
    // Turning "repeats monthly" off stops the whole series.
    if (old.recurring && !income.recurring && old.seriesId != null) {
      for (var k = 0; k < incomes.length; k++) {
        if (k != i && incomes[k].seriesId == old.seriesId) {
          incomes[k] = incomes[k].copyWith(recurring: false);
          changed.add(incomes[k]);
        }
      }
    }
    _changed();
    for (final x in changed) {
      _push((c) => c.putRecord('incomes', x.id, x.toJson()));
    }
  }

  void deleteIncome(String id) {
    incomes.removeWhere((x) => x.id == id);
    _changed();
    _push((c) => c.deleteRecord('incomes', id));
  }

  /// Adds a category and returns it.
  CustomCategory addCustomCategory({
    required String name,
    required String iconKey,
    required String colorKey,
    required CategoryKind kind,
  }) {
    final created = CustomCategory(
      id: '${CustomCategory.idPrefix}${newId()}',
      name: name.trim(),
      iconKey: iconKey,
      colorKey: colorKey,
      kind: kind,
    );
    customCategories.add(created);
    CategoryRegistry.apply(customCategories);
    _changed();
    _pushSettings();
    return created;
  }

  void updateCustomCategory(CustomCategory category) {
    final i = customCategories.indexWhere((x) => x.id == category.id);
    if (i < 0) return;
    customCategories[i] = category;
    CategoryRegistry.apply(customCategories);
    _changed();
    _pushSettings();
  }

  /// Removes a category. Records that used it fall back to "Other", which is
  /// what [categoryById] returns for an id it no longer knows.
  void deleteCustomCategory(String id) {
    customCategories.removeWhere((x) => x.id == id);
    categoryLimits.remove(id);
    CategoryRegistry.apply(customCategories);
    _changed();
    _pushSettings();
  }

  int expensesUsingCategory(String categoryId) =>
      expenses.where((e) => e.categoryId == categoryId).length;

  int incomesUsingCategory(String categoryId) =>
      incomes.where((i) => i.typeId == categoryId).length;

  /// How many saved records still point at [categoryId].
  int recordsUsingCategory(String categoryId) =>
      expensesUsingCategory(categoryId) + incomesUsingCategory(categoryId);

  void saveBudget({
    required int budget,
    required Map<String, int> limits,
    required bool alert,
  }) {
    monthlyBudget = budget;
    categoryLimits = Map.of(limits);
    alertAt80 = alert;
    _changed();
    _pushSettings();
  }

  void setAlertAt80(bool value) {
    alertAt80 = value;
    _changed();
    _pushSettings();
  }

  void setCurrency(String code) {
    currencyCode = code;
    _changed();
    _pushSettings();
  }

  void updateProfile({required String name, required String email}) {
    profile = UserProfile(name: name, email: email);
    _changed();
    _pushSettings();
  }

  /// Starts without an account: data stays on this device until a backup
  /// account is connected on the Profile screen.
  void signIn({required String name, required String email}) {
    profile = UserProfile(name: name, email: email);
    _materializeRecurring(DateTime.now());
    _changed();
    _pushSettings();
  }

  /// Signs in with Google from the welcome screen. Restores the backup of
  /// that account, if there is one. Returns false if the user cancelled.
  Future<bool> signInWithGoogle() async {
    final c = cloud;
    if (c == null) throw StateError('Backup is not set up in this build.');
    final account = await c.connect(chooseAccount: true);
    if (account == null) return false;
    await _mergeFromCloud(c);
    final fallbackName = account.name?.trim().isNotEmpty == true
        ? account.name!.trim()
        : account.email.split('@').first;
    profile ??= UserProfile(name: fallbackName, email: account.email);
    _changed();
    await _fullSync();
    return true;
  }

  /// Signs out and disconnects the backup account. Data stays on this device.
  Future<void> signOut() async {
    _snapshotTimer?.cancel();
    final c = cloud;
    if (c != null && c.account != null) {
      try {
        await c.disconnect();
      } catch (e) {
        debugPrint('Could not sign out of Firebase: $e');
      }
    }
    profile = null;
    _changed();
  }

  /// Removes every record and setting, here and in the cloud.
  /// Throws if the cloud data could not be deleted; nothing is removed then.
  Future<void> deleteAccount() async {
    _snapshotTimer?.cancel();
    final c = cloud;
    if (c != null && c.account != null) await c.deleteEverything();
    profile = null;
    expenses.clear();
    incomes.clear();
    monthlyBudget = defaultBudget;
    categoryLimits = Map.of(defaultLimits);
    customCategories.clear();
    CategoryRegistry.reset();
    alertAt80 = true;
    autoBackup = true;
    lastBackup = null;
    currencyCode = 'USD';
    recurringCheckedThrough = null;
    await _prefs?.remove(storageKey);
    notifyListeners();
  }

  @override
  void dispose() {
    _snapshotTimer?.cancel();
    super.dispose();
  }

  // -------------------------------------------------------- recurring income

  /// Adds the monthly copies of recurring incomes that have come due since
  /// the last check, and returns them.
  List<Income> _materializeRecurring(DateTime now) {
    final from = recurringCheckedThrough;
    final latest = <String, Income>{};
    for (final i in incomes) {
      final sid = i.seriesId;
      if (!i.recurring || sid == null) continue;
      final cur = latest[sid];
      if (cur == null || i.date.isAfter(cur.date)) latest[sid] = i;
    }
    final added = <Income>[];
    for (final last in latest.values) {
      for (var k = 1; k <= 36; k++) {
        final next = addMonths(last.date, k);
        if (next.isAfter(now)) break;
        if (from != null && !next.isAfter(from)) continue;
        final copy = last.copyWith(id: newId(), date: next);
        incomes.add(copy);
        added.add(copy);
      }
    }
    recurringCheckedThrough = now;
    if (added.isNotEmpty) _sort();
    return added;
  }
}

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
