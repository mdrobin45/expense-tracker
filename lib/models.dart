import 'package:flutter/material.dart';

/// Whether a category can be used for expenses, income, or both.
enum CategoryKind { expense, income, both }

extension CategoryKindJson on CategoryKind {
  String get key => name;

  bool get allowsExpense => this != CategoryKind.income;
  bool get allowsIncome => this != CategoryKind.expense;

  String get label => switch (this) {
        CategoryKind.expense => 'Expenses',
        CategoryKind.income => 'Income',
        CategoryKind.both => 'Both',
      };

  static CategoryKind fromKey(String? k) => CategoryKind.values.firstWhere(
        (v) => v.name == k,
        orElse: () => CategoryKind.expense,
      );
}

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
    this.custom = false,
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

  /// True for categories the user made, which can be edited and deleted.
  final bool custom;
}

// ---------------------------------------------------------------- icons

/// The icons a custom category can choose from. Keys are stored in the
/// saved data, so renaming one would orphan existing categories: add new
/// entries instead of changing these keys.
///
/// Every value is a const [IconData] so `--tree-shake-icons` keeps them in
/// release builds.
const categoryIconLibrary = <String, IconData>{
  'restaurant': Icons.restaurant_outlined,
  'cafe': Icons.local_cafe_outlined,
  'groceries': Icons.local_grocery_store_outlined,
  'shopping': Icons.shopping_bag_outlined,
  'clothing': Icons.checkroom_outlined,
  'car': Icons.directions_car_outlined,
  'fuel': Icons.local_gas_station_outlined,
  'flight': Icons.flight_outlined,
  'home': Icons.home_outlined,
  'bills': Icons.receipt_long_outlined,
  'utilities': Icons.bolt_outlined,
  'phone': Icons.smartphone_outlined,
  'health': Icons.favorite_outline,
  'fitness': Icons.fitness_center_outlined,
  'school': Icons.school_outlined,
  'entertainment': Icons.movie_outlined,
  'pets': Icons.pets_outlined,
  'gift': Icons.card_giftcard_outlined,
  'savings': Icons.savings_outlined,
  'work': Icons.work_outline,
};

/// Fallback used when a saved icon key is not in the library.
const fallbackIconKey = 'shopping';

IconData categoryIcon(String key) =>
    categoryIconLibrary[key] ?? categoryIconLibrary[fallbackIconKey]!;

// --------------------------------------------------------------- colours

/// A category's icon and chart colours, kept together so a custom category
/// looks like the built-in ones.
class CategorySwatch {
  const CategorySwatch(this.key, this.fg, this.bg, this.accent);

  final String key;
  final Color fg;
  final Color bg;
  final Color accent;
}

const categorySwatches = <CategorySwatch>[
  CategorySwatch(
      'indigo', Color(0xFF4F46E5), Color(0xFFE6E6FB), Color(0xFF4F46E5)),
  CategorySwatch(
      'teal', Color(0xFF0B7A6F), Color(0xFFDCF1EE), Color(0xFF0D9488)),
  CategorySwatch(
      'amber', Color(0xFF92610A), Color(0xFFFBEBD2), Color(0xFFF59E0B)),
  CategorySwatch(
      'pink', Color(0xFFBE185D), Color(0xFFFBE3EE), Color(0xFFEC4899)),
  CategorySwatch(
      'green', Color(0xFF15803D), Color(0xFFDEF3E4), Color(0xFF16A34A)),
  CategorySwatch(
      'blue', Color(0xFF1D4ED8), Color(0xFFE0E9FD), Color(0xFF3B82F6)),
  CategorySwatch(
      'purple', Color(0xFF7E22CE), Color(0xFFF1E4FC), Color(0xFFA855F7)),
  CategorySwatch(
      'slate', Color(0xFF475569), Color(0xFFEDEFF3), Color(0xFF94A3B8)),
];

CategorySwatch swatchByKey(String key) => categorySwatches.firstWhere(
      (s) => s.key == key,
      orElse: () => categorySwatches.first,
    );

// ------------------------------------------------------- custom category

/// A category the user created. Saved with the rest of the settings, so it
/// travels to Firebase under the signed-in account.
class CustomCategory {
  const CustomCategory({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorKey,
    required this.kind,
  });

  final String id;
  final String name;
  final String iconKey;
  final String colorKey;
  final CategoryKind kind;

  /// Ids carry this prefix so they can never collide with a built-in id
  /// such as `food` or `other`.
  static const idPrefix = 'cat_';

  /// Keeps filter pills and chart labels narrow.
  static String shortNameFor(String name) {
    final trimmed = name.trim();
    if (trimmed.length <= 12) return trimmed;
    final first = trimmed.split(RegExp(r'\s+')).first;
    return first.length <= 12 ? first : '${first.substring(0, 11)}…';
  }

  Category toCategory() {
    final s = swatchByKey(colorKey);
    return Category(
      id: id,
      name: name,
      shortName: shortNameFor(name),
      icon: categoryIcon(iconKey),
      fg: s.fg,
      bg: s.bg,
      accent: s.accent,
      custom: true,
    );
  }

  CustomCategory copyWith({
    String? name,
    String? iconKey,
    String? colorKey,
    CategoryKind? kind,
  }) {
    return CustomCategory(
      id: id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorKey: colorKey ?? this.colorKey,
      kind: kind ?? this.kind,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': iconKey,
        'color': colorKey,
        'kind': kind.key,
      };

  factory CustomCategory.fromJson(Map<String, dynamic> j) => CustomCategory(
        id: j['id'] as String,
        name: j['name'] as String? ?? 'Category',
        iconKey: j['icon'] as String? ?? fallbackIconKey,
        colorKey: j['color'] as String? ?? categorySwatches.first.key,
        kind: CategoryKindJson.fromKey(j['kind'] as String?),
      );
}

// ------------------------------------------------------------ built-ins

const builtInCategories = <Category>[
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
  // Stays last: it is the fallback for ids that no longer exist.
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

const builtInIncomeTypes = <Category>[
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
  // Stays last: fallback, as above.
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

// ------------------------------------------------------------- registry

/// The category lists the whole app reads, built-ins plus the user's own.
///
/// [Expense.category] and [Income.type] look categories up by id from
/// anywhere in the widget tree, so the lists have to be reachable without a
/// [BuildContext]. `AppState` calls [apply] whenever the user's custom
/// categories change, and nothing else writes to it.
class CategoryRegistry {
  CategoryRegistry._();

  static List<Category> _expense = builtInCategories;
  static List<Category> _income = builtInIncomeTypes;

  static List<Category> get expense => _expense;
  static List<Category> get income => _income;

  /// Rebuilds both lists. Custom entries sit after the built-ins but before
  /// "Other", which has to stay last to work as the unknown-id fallback.
  static void apply(List<CustomCategory> custom) {
    List<Category> build(List<Category> builtIn, bool Function(CustomCategory) wanted) {
      final mine = [
        for (final c in custom)
          if (wanted(c)) c.toCategory(),
      ];
      return List.unmodifiable([
        ...builtIn.take(builtIn.length - 1),
        ...mine,
        builtIn.last,
      ]);
    }

    _expense = build(builtInCategories, (c) => c.kind.allowsExpense);
    _income = build(builtInIncomeTypes, (c) => c.kind.allowsIncome);
  }

  /// Back to built-ins only.
  static void reset() {
    _expense = builtInCategories;
    _income = builtInIncomeTypes;
  }
}

/// Expense categories: built-ins plus the user's own.
List<Category> get categories => CategoryRegistry.expense;

/// Income types: built-ins plus the user's own.
List<Category> get incomeTypes => CategoryRegistry.income;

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
