import 'package:flutter/material.dart';

/// A spending category or an income source type.
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.shortName,
    required this.icon,
    required this.fg,
    required this.bg,
    required this.accent,
  });

  final String id;
  final String name;
  final String shortName;
  final IconData icon;

  /// Icon colour.
  final Color fg;

  /// Icon tile background.
  final Color bg;

  /// Chart / progress bar colour.
  final Color accent;
}

const categories = <Category>[
  Category(
    id: 'food',
    name: 'Food & Drink',
    shortName: 'Food',
    icon: Icons.local_cafe_outlined,
    fg: Color(0xFF4F46E5),
    bg: Color(0xFFE6E6FB),
    accent: Color(0xFF4F46E5),
  ),
  Category(
    id: 'shopping',
    name: 'Shopping',
    shortName: 'Shopping',
    icon: Icons.shopping_bag_outlined,
    fg: Color(0xFF0B7A6F),
    bg: Color(0xFFDCF1EE),
    accent: Color(0xFF0D9488),
  ),
  Category(
    id: 'transport',
    name: 'Transport',
    shortName: 'Transport',
    icon: Icons.directions_car_outlined,
    fg: Color(0xFF92610A),
    bg: Color(0xFFFBEBD2),
    accent: Color(0xFFF59E0B),
  ),
  Category(
    id: 'bills',
    name: 'Bills',
    shortName: 'Bills',
    icon: Icons.receipt_outlined,
    fg: Color(0xFFBE185D),
    bg: Color(0xFFFBE3EE),
    accent: Color(0xFFEC4899),
  ),
  Category(
    id: 'subs',
    name: 'Subscriptions',
    shortName: 'Subscriptions',
    icon: Icons.music_note_outlined,
    fg: Color(0xFF15803D),
    bg: Color(0xFFDEF3E4),
    accent: Color(0xFF16A34A),
  ),
  Category(
    id: 'other',
    name: 'Other',
    shortName: 'Other',
    icon: Icons.more_horiz,
    fg: Color(0xFF475569),
    bg: Color(0xFFEDEFF3),
    accent: Color(0xFF94A3B8),
  ),
];

const incomeTypes = <Category>[
  Category(
    id: 'salary',
    name: 'Salary',
    shortName: 'Salary',
    icon: Icons.payments_outlined,
    fg: Color(0xFF15803D),
    bg: Color(0xFFDEF3E4),
    accent: Color(0xFF16A34A),
  ),
  Category(
    id: 'freelance',
    name: 'Freelance',
    shortName: 'Freelance',
    icon: Icons.laptop_mac_outlined,
    fg: Color(0xFF4F46E5),
    bg: Color(0xFFE6E6FB),
    accent: Color(0xFF4F46E5),
  ),
  Category(
    id: 'investments',
    name: 'Investments',
    shortName: 'Investments',
    icon: Icons.trending_up,
    fg: Color(0xFF0B7A6F),
    bg: Color(0xFFDCF1EE),
    accent: Color(0xFF0D9488),
  ),
  Category(
    id: 'other',
    name: 'Other income',
    shortName: 'Other',
    icon: Icons.storefront_outlined,
    fg: Color(0xFF92610A),
    bg: Color(0xFFFBEBD2),
    accent: Color(0xFFF59E0B),
  ),
];

Category categoryById(String id) =>
    categories.firstWhere((c) => c.id == id, orElse: () => categories.last);

Category incomeTypeById(String id) =>
    incomeTypes.firstWhere((c) => c.id == id, orElse: () => incomeTypes.last);

class Expense {
  const Expense({
    required this.id,
    required this.title,
    required this.amountCents,
    required this.categoryId,
    required this.date,
  });

  final String id;
  final String title;
  final int amountCents;
  final String categoryId;
  final DateTime date;

  Category get category => categoryById(categoryId);

  Expense copyWith({
    String? title,
    int? amountCents,
    String? categoryId,
    DateTime? date,
  }) {
    return Expense(
      id: id,
      title: title ?? this.title,
      amountCents: amountCents ?? this.amountCents,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amountCents,
        'category': categoryId,
        'date': date.toIso8601String(),
      };

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        amountCents: (j['amount'] as num).toInt(),
        categoryId: j['category'] as String? ?? 'other',
        date: DateTime.parse(j['date'] as String),
      );
}

class Income {
  const Income({
    required this.id,
    required this.title,
    required this.amountCents,
    required this.typeId,
    required this.date,
    this.recurring = false,
    this.seriesId,
  });

  final String id;
  final String title;
  final int amountCents;
  final String typeId;
  final DateTime date;

  /// Repeats every month. All occurrences share [seriesId].
  final bool recurring;
  final String? seriesId;

  Category get type => incomeTypeById(typeId);

  Income copyWith({
    String? id,
    String? title,
    int? amountCents,
    String? typeId,
    DateTime? date,
    bool? recurring,
    String? seriesId,
  }) {
    return Income(
      id: id ?? this.id,
      title: title ?? this.title,
      amountCents: amountCents ?? this.amountCents,
      typeId: typeId ?? this.typeId,
      date: date ?? this.date,
      recurring: recurring ?? this.recurring,
      seriesId: seriesId ?? this.seriesId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amountCents,
        'type': typeId,
        'date': date.toIso8601String(),
        'recurring': recurring,
        'series': seriesId,
      };

  factory Income.fromJson(Map<String, dynamic> j) => Income(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        amountCents: (j['amount'] as num).toInt(),
        typeId: j['type'] as String? ?? 'other',
        date: DateTime.parse(j['date'] as String),
        recurring: j['recurring'] as bool? ?? false,
        seriesId: j['series'] as String?,
      );
}

/// An expense or an income, for lists that show both.
class TransactionItem {
  const TransactionItem.expense(Expense this.expense) : income = null;
  const TransactionItem.income(Income this.income) : expense = null;

  final Expense? expense;
  final Income? income;

  bool get isIncome => income != null;
  DateTime get date => expense?.date ?? income!.date;
  String get title => expense?.title ?? income!.title;
  int get amountCents => expense?.amountCents ?? income!.amountCents;
  Category get category => expense?.category ?? income!.type;
}

class UserProfile {
  const UserProfile({required this.name, required this.email});

  final String name;
  final String email;

  List<String> get _parts =>
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();

  String get firstName => _parts.isEmpty ? '' : _parts.first;

  String get initials {
    final p = _parts;
    if (p.isEmpty) return '?';
    return (p.first[0] + (p.length > 1 ? p[1][0] : '')).toUpperCase();
  }

  Map<String, dynamic> toJson() => {'name': name, 'email': email};

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        name: j['name'] as String? ?? '',
        email: j['email'] as String? ?? '',
      );
}

class Currency {
  const Currency(this.code, this.symbol, this.name);
  final String code;
  final String symbol;
  final String name;
}

const currencies = <Currency>[
  Currency('USD', '\$', 'US Dollar'),
  Currency('EUR', '€', 'Euro'),
  Currency('GBP', '£', 'British Pound'),
  Currency('INR', '₹', 'Indian Rupee'),
  Currency('JPY', '¥', 'Japanese Yen'),
  Currency('CAD', 'CA\$', 'Canadian Dollar'),
  Currency('AUD', 'A\$', 'Australian Dollar'),
  Currency('BDT', '৳', 'Bangladeshi Taka'),
];
