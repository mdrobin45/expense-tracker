import 'package:expense_tracker/app_state.dart';
import 'package:expense_tracker/cloud_backup.dart';
import 'package:expense_tracker/format.dart';
import 'package:expense_tracker/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('money', () {
    test('formats with separators and cents', () {
      expect(money(165000, '\$'), '\$1,650.00');
      expect(money(-850, '\$'), '−\$8.50');
      expect(money(250000, '\$', showCents: false), '\$2,500');
    });
  });

  group('keypad', () {
    test('follows the prototype rules', () {
      var a = '0';
      for (final k in ['1', '6', '9', '.', '9', '9', '9']) {
        a = applyKeypadKey(a, k);
      }
      expect(a, '169.99'); // third decimal ignored
      expect(applyKeypadKey('5', 'back'), '0');
      expect(applyKeypadKey('5.', '.'), '5.');
      expect(applyKeypadKey('1234567', '8'), '1234567'); // 7-digit cap
    });

    test('parses input to cents', () {
      expect(parseCents('169.99'), 16999);
      expect(parseCents('1,250.5'), 125050);
      expect(parseCents('12.'), 1200);
      expect(parseCents(''), isNull);
    });
  });

  group('dates', () {
    test('addMonths clamps the day', () {
      expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
      expect(addMonths(DateTime(2026, 1, 15), -1), DateTime(2025, 12, 15));
    });
  });

  group('AppState', () {
    late AppState state;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      state = AppState(prefs: await SharedPreferences.getInstance());
      await state.load();
      state.signIn(name: 'Garcia Alvarez', email: 'g@example.com');
    });

    test('totals expenses by month and category', () {
      final now = DateTime.now();
      state.addExpense(Expense(
          id: 'a', title: 'Coffee', amountCents: 850, categoryId: 'food', date: now));
      state.addExpense(Expense(
          id: 'b', title: 'Bus', amountCents: 1420, categoryId: 'transport', date: now));
      final month = monthStart(now);
      expect(state.spentIn(month), 2270);
      expect(state.spentIn(month, categoryId: 'food'), 850);
      expect(state.spendByCategory(month).first.key.id, 'transport');
    });

    test('data survives a reload', () async {
      state.addExpense(Expense(
          id: 'x', title: 'Lunch', amountCents: 1875, categoryId: 'food', date: DateTime.now()));
      final prefs = await SharedPreferences.getInstance();
      final reloaded = AppState(prefs: prefs);
      await reloaded.load();
      expect(reloaded.profile?.name, 'Garcia Alvarez');
      expect(reloaded.expenses.single.title, 'Lunch');
    });

    test('delete account wipes everything', () async {
      state.addExpense(Expense(
          id: 'x', title: 'Lunch', amountCents: 1875, categoryId: 'food', date: DateTime.now()));
      await state.deleteAccount();
      expect(state.profile, isNull);
      expect(state.expenses, isEmpty);
    });

    test('starts with no data', () {
      expect(state.expenses, isEmpty);
      expect(state.incomes, isEmpty);
      expect(state.monthlyBudget, 0);
    });

    test('recent transactions mix income and expenses', () {
      final now = DateTime.now();
      state.addExpense(Expense(
          id: 'e', title: 'Lunch', amountCents: 1875, categoryId: 'food',
          date: now.subtract(const Duration(hours: 2))));
      state.addIncome(Income(
          id: 'i', title: 'Salary', amountCents: 300000, typeId: 'salary',
          date: now.subtract(const Duration(hours: 1))));
      final recent = state.recentTransactions();
      expect(recent.map((t) => t.title), ['Salary', 'Lunch']);
      expect(recent.first.isIncome, isTrue);
    });
  });

  group('automatic backup', () {
    late FakeCloud cloud;
    late AppState state;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      cloud = FakeCloud();
      state = AppState(prefs: await SharedPreferences.getInstance(), cloud: cloud);
      await state.load();
      state.signIn(name: 'Garcia Alvarez', email: 'g@example.com');
    });

    Expense lunch() => Expense(
        id: 'x', title: 'Lunch', amountCents: 1875, categoryId: 'food', date: DateTime.now());

    test('does nothing until an account is connected', () {
      state.addExpense(lunch());
      expect(cloud.expenses, isEmpty);
      expect(state.backupConnected, isFalse);
    });

    test('connecting backs up existing data and every later change', () async {
      state.addExpense(lunch());
      expect(await state.connectBackup(), isTrue);
      expect(state.backupEmail, 'me@gmail.com');
      expect(cloud.expenses.keys.toList(), ['x']);

      state.updateExpense(lunch().copyWith(amountCents: 2000));
      expect(cloud.expenses['x']!['amount'], 2000);

      state.deleteExpense('x');
      expect(cloud.expenses, isEmpty);

      state.setCurrency('BDT');
      expect(cloud.settings['currency'], 'BDT');
    });

    test('turning automatic backup off stops syncing', () async {
      await state.connectBackup();
      state.setAutoBackup(false);
      state.addExpense(lunch());
      expect(cloud.expenses, isEmpty);
    });

    test('connecting restores records from the cloud', () async {
      cloud.expenses['old'] = Expense(
              id: 'old', title: 'Rent', amountCents: 90000, categoryId: 'bills',
              date: DateTime(2026, 1, 1))
          .toJson();
      await state.connectBackup();
      expect(state.expenses.map((e) => e.id), contains('old'));
    });

    test('cancelling the account picker changes nothing', () async {
      cloud.cancel = true;
      expect(await state.connectBackup(), isFalse);
      expect(state.backupConnected, isFalse);
    });
  });
}

/// In-memory stand-in for Firebase. Writes complete straight away.
class FakeCloud implements CloudBackup {
  bool cancel = false;
  CloudAccount? _account;
  Map<String, dynamic> settings = {};
  final expenses = <String, Map<String, dynamic>>{};
  final incomes = <String, Map<String, dynamic>>{};

  Map<String, Map<String, dynamic>> _col(String name) =>
      name == 'expenses' ? expenses : incomes;

  @override
  CloudAccount? get account => _account;

  @override
  Future<CloudAccount?> connect({bool chooseAccount = false}) async {
    if (cancel) return null;
    return _account = const CloudAccount(uid: 'u1', email: 'me@gmail.com');
  }

  @override
  Future<void> disconnect() async {
    _account = null;
  }

  @override
  Future<CloudData> fetch() async => CloudData(
        settings: settings.isEmpty ? null : settings,
        expenses: expenses.values.toList(),
        incomes: incomes.values.toList(),
      );

  @override
  Future<void> putRecord(
      String collection, String id, Map<String, dynamic> data) async {
    _col(collection)[id] = data;
  }

  @override
  Future<void> deleteRecord(String collection, String id) async {
    _col(collection).remove(id);
  }

  @override
  Future<void> putSettings(Map<String, dynamic> s) async {
    settings.addAll(s);
  }

  @override
  Future<void> replaceAll({
    required Map<String, dynamic> settings,
    required Map<String, Map<String, dynamic>> expenses,
    required Map<String, Map<String, dynamic>> incomes,
  }) async {
    this.settings = Map.of(settings);
    this.expenses
      ..clear()
      ..addAll(expenses);
    this.incomes
      ..clear()
      ..addAll(incomes);
  }

  @override
  Future<void> uploadSnapshot(String json) async {}

  @override
  Future<void> deleteEverything() async {
    settings = {};
    expenses.clear();
    incomes.clear();
    _account = null;
  }
}
