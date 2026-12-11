import 'package:expense_tracker/app_state.dart';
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
      state.signIn(name: 'Garcia Alvarez', email: 'g@example.com', sampleData: false);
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
  });
}
