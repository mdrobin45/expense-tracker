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

  group('custom categories', () {
    late AppState state;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      state = AppState(prefs: await SharedPreferences.getInstance());
      await state.load();
      state.signIn(name: 'Garcia Alvarez', email: 'g@example.com');
    });

    tearDown(CategoryRegistry.reset);

    CustomCategory addGroceries({CategoryKind kind = CategoryKind.expense}) =>
        state.addCustomCategory(
            name: 'Groceries',
            iconKey: 'groceries',
            colorKey: 'teal',
            kind: kind);

    test('a new category shows up in the expense list, before Other', () {
      final c = addGroceries();
      expect(c.id, startsWith(CustomCategory.idPrefix));
      expect(categories.map((x) => x.id), contains(c.id));
      expect(categories.last.id, 'other', reason: 'Other stays the fallback');
      expect(incomeTypes.map((x) => x.id), isNot(contains(c.id)));
    });

    test('kind decides which pickers it appears in', () {
      final income = state.addCustomCategory(
          name: 'Royalties',
          iconKey: 'work',
          colorKey: 'green',
          kind: CategoryKind.income);
      final both = state.addCustomCategory(
          name: 'Side project',
          iconKey: 'savings',
          colorKey: 'blue',
          kind: CategoryKind.both);

      expect(categories.map((c) => c.id), isNot(contains(income.id)));
      expect(incomeTypes.map((c) => c.id), contains(income.id));
      expect(categories.map((c) => c.id), contains(both.id));
      expect(incomeTypes.map((c) => c.id), contains(both.id));
    });

    test('transactions resolve the icon and colour of their category', () {
      final c = addGroceries();
      final e = Expense(
          id: 'e1',
          title: 'Veg',
          amountCents: 900,
          categoryId: c.id,
          date: DateTime.now());
      state.addExpense(e);
      expect(e.category.name, 'Groceries');
      expect(e.category.icon, categoryIconLibrary['groceries']);
      expect(e.category.accent, swatchByKey('teal').accent);
      expect(e.category.custom, isTrue);
    });

    test('editing renames it everywhere it is shown', () {
      final c = addGroceries();
      state.addExpense(Expense(
          id: 'e1',
          title: 'Veg',
          amountCents: 900,
          categoryId: c.id,
          date: DateTime.now()));
      state.updateCustomCategory(c.copyWith(name: 'Food shopping'));
      expect(state.expenses.single.category.name, 'Food shopping');
    });

    test('deleting one leaves its records pointing at Other', () {
      final c = addGroceries();
      state.addExpense(Expense(
          id: 'e1',
          title: 'Veg',
          amountCents: 900,
          categoryId: c.id,
          date: DateTime.now()));
      expect(state.recordsUsingCategory(c.id), 1);

      state.deleteCustomCategory(c.id);
      expect(state.customCategories, isEmpty);
      // The record survives; only its label falls back.
      expect(state.expenses.single.id, 'e1');
      expect(state.expenses.single.category.id, 'other');
    });

    test('counts records per side, so narrowing a kind can be explained', () {
      final c = addGroceries(kind: CategoryKind.both);
      state.addExpense(Expense(
          id: 'e1',
          title: 'Veg',
          amountCents: 900,
          categoryId: c.id,
          date: DateTime.now()));
      state.addIncome(Income(
          id: 'i1',
          title: 'Refund',
          amountCents: 500,
          typeId: c.id,
          date: DateTime.now()));

      expect(state.expensesUsingCategory(c.id), 1);
      expect(state.incomesUsingCategory(c.id), 1);
      expect(state.recordsUsingCategory(c.id), 2);

      // Narrowing to income only drops it from the expense list, and the
      // expense falls back to Other. The editor warns before this happens.
      state.updateCustomCategory(c.copyWith(kind: CategoryKind.income));
      expect(categories.map((x) => x.id), isNot(contains(c.id)));
      expect(state.expenses.single.category.id, 'other');
      expect(state.incomes.single.type.id, c.id);
    });

    test('a long name is shortened for filter pills', () {
      final c = state.addCustomCategory(
          name: 'Household maintenance',
          iconKey: 'home',
          colorKey: 'amber',
          kind: CategoryKind.expense);
      expect(c.toCategory().name, 'Household maintenance');
      expect(c.toCategory().shortName.length, lessThanOrEqualTo(12));
    });

    test('an unknown icon key falls back instead of throwing', () {
      final c = CustomCategory.fromJson(const {
        'id': 'cat_1',
        'name': 'Mystery',
        'icon': 'no_such_icon',
        'color': 'no_such_colour',
        'kind': 'nonsense',
      });
      expect(c.toCategory().icon, categoryIconLibrary[fallbackIconKey]);
      expect(c.kind, CategoryKind.expense);
    });

    test('categories survive a reload', () async {
      final c = addGroceries(kind: CategoryKind.both);
      final reloaded = AppState(prefs: await SharedPreferences.getInstance());
      await reloaded.load();
      expect(reloaded.customCategories.single.id, c.id);
      expect(reloaded.customCategories.single.name, 'Groceries');
      expect(reloaded.customCategories.single.kind, CategoryKind.both);
      expect(categories.map((x) => x.id), contains(c.id));
    });

    test('a fresh AppState does not inherit the previous registry', () async {
      addGroceries();
      SharedPreferences.setMockInitialValues({});
      final fresh = AppState(prefs: await SharedPreferences.getInstance());
      await fresh.load();
      expect(fresh.customCategories, isEmpty);
      expect(categories.length, builtInCategories.length);
    });

    test('delete account clears them', () async {
      addGroceries();
      await state.deleteAccount();
      expect(state.customCategories, isEmpty);
      expect(categories.length, builtInCategories.length);
    });
  });

  group('custom categories and backup', () {
    late FakeCloud cloud;
    late AppState state;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      cloud = FakeCloud();
      state = AppState(
          prefs: await SharedPreferences.getInstance(), cloud: cloud);
      await state.load();
      state.signIn(name: 'Garcia Alvarez', email: 'g@example.com');
    });

    tearDown(CategoryRegistry.reset);

    test('they are written to the account settings', () async {
      await state.connectBackup();
      final c = state.addCustomCategory(
          name: 'Groceries',
          iconKey: 'groceries',
          colorKey: 'teal',
          kind: CategoryKind.both);

      final saved = cloud.settings['customCategories'] as List;
      expect(saved.single['id'], c.id);
      expect(saved.single['name'], 'Groceries');
      expect(saved.single['kind'], 'both');
    });

    test('connecting restores categories the device does not have', () async {
      cloud.settings['customCategories'] = [
        const CustomCategory(
          id: 'cat_cloud',
          name: 'Tuition',
          iconKey: 'school',
          colorKey: 'pink',
          kind: CategoryKind.expense,
        ).toJson(),
      ];
      // A record on the device means settings are not copied wholesale.
      state.addExpense(Expense(
          id: 'e1',
          title: 'Lunch',
          amountCents: 1875,
          categoryId: 'food',
          date: DateTime.now()));

      await state.connectBackup();
      expect(state.customCategories.map((c) => c.id), contains('cat_cloud'));
      expect(categoryById('cat_cloud').name, 'Tuition');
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
