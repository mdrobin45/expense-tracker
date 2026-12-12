import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';

/// "Categories" screen: the built-in categories, plus the ones the user
/// made, which can be added, edited and deleted here.
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final state = AppScope.read(context);
    final draft = await _openEditor(context);
    if (draft == null) return;
    state.addCustomCategory(
      name: draft.name,
      iconKey: draft.iconKey,
      colorKey: draft.colorKey,
      kind: draft.kind,
    );
    if (context.mounted) showSnack(context, '${draft.name} added');
  }

  Future<void> _edit(BuildContext context, CustomCategory existing) async {
    final state = AppScope.read(context);
    final result = await _openEditor(context, existing: existing);
    if (result == null) return;
    if (result.deleted) {
      state.deleteCustomCategory(existing.id);
      if (context.mounted) showSnack(context, '${existing.name} deleted');
      return;
    }
    state.updateCustomCategory(existing.copyWith(
      name: result.name,
      iconKey: result.iconKey,
      colorKey: result.colorKey,
      kind: result.kind,
    ));
    if (context.mounted) showSnack(context, 'Category saved');
  }

  Future<_EditorResult?> _openEditor(BuildContext context,
      {CustomCategory? existing}) {
    return Navigator.of(context).push<_EditorResult>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _CategoryEditorScreen(existing: existing),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final mine = state.customCategories;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const TopBar(title: 'Categories', leading: BackButtonSquare()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                children: [
                  SectionHeader(
                    title: 'Your categories',
                    trailing: mine.isEmpty
                        ? null
                        : Pill(label: '${mine.length}'),
                  ),
                  const SizedBox(height: 10),
                  if (mine.isEmpty)
                    const EmptyHint(
                      icon: Icons.category_outlined,
                      text: 'No categories of your own yet. Add one to use it '
                          'when logging expenses and income.',
                    )
                  else
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 4),
                      child: Column(
                        children: [
                          for (var i = 0; i < mine.length; i++) ...[
                            if (i > 0)
                              const Divider(
                                  height: 1, color: AppColors.divider),
                            _CustomRow(
                              category: mine[i],
                              used: state.recordsUsingCategory(mine[i].id),
                              onTap: () => _edit(context, mine[i]),
                            ),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: 20),
                  const SectionHeader(title: 'Built in'),
                  const SizedBox(height: 10),
                  _BuiltInCard(
                    label: 'Expenses',
                    items: builtInCategories,
                  ),
                  const SizedBox(height: 10),
                  _BuiltInCard(
                    label: 'Income',
                    items: builtInIncomeTypes,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Built-in categories cannot be changed. Deleting one of '
                    'your own moves its past records to "Other".',
                    style: txt(12, color: AppColors.muted, height: 1.5),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: PrimaryButton(
                label: 'Add category',
                onPressed: () => _add(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomRow extends StatelessWidget {
  const _CustomRow({
    required this.category,
    required this.used,
    required this.onTap,
  });

  final CustomCategory category;
  final int used;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = category.toCategory();
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            IconBadge(icon: c.icon, fg: c.fg, bg: c.bg),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.name,
                      style: txt(14, weight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(
                    used == 0
                        ? category.kind.label
                        : '${category.kind.label} · $used '
                            '${used == 1 ? 'record' : 'records'}',
                    style: txt(12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.muted, size: 20),
          ],
        ),
      ),
    );
  }
}

class _BuiltInCard extends StatelessWidget {
  const _BuiltInCard({required this.label, required this.items});

  final String label;
  final List<Category> items;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: txt(12, weight: FontWeight.w600, color: AppColors.muted)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in items)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconBadge(
                        icon: c.icon,
                        fg: c.fg,
                        bg: c.bg,
                        size: 28,
                        radius: 9,
                        iconSize: 15),
                    const SizedBox(width: 6),
                    Text(c.name, style: txt(12)),
                    const SizedBox(width: 6),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// What the editor hands back to [CategoriesScreen].
class _EditorResult {
  const _EditorResult({
    required this.name,
    required this.iconKey,
    required this.colorKey,
    required this.kind,
  }) : deleted = false;

  const _EditorResult.deleted()
      : name = '',
        iconKey = '',
        colorKey = '',
        kind = CategoryKind.expense,
        deleted = true;

  final String name;
  final String iconKey;
  final String colorKey;
  final CategoryKind kind;
  final bool deleted;
}

/// Add / edit one custom category: name, icon, colour and where it applies.
class _CategoryEditorScreen extends StatefulWidget {
  const _CategoryEditorScreen({this.existing});

  final CustomCategory? existing;

  @override
  State<_CategoryEditorScreen> createState() => _CategoryEditorScreenState();
}

class _CategoryEditorScreenState extends State<_CategoryEditorScreen> {
  late final TextEditingController _name =
      TextEditingController(text: widget.existing?.name ?? '');
  late String _iconKey = widget.existing?.iconKey ?? fallbackIconKey;
  late String _colorKey =
      widget.existing?.colorKey ?? categorySwatches.first.key;
  late CategoryKind _kind = widget.existing?.kind ?? CategoryKind.expense;
  String? _error;

  bool get _editing => widget.existing != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Rejects a blank name, or one already taken by another category.
  String? _validate(String name) {
    if (name.isEmpty) return 'Give the category a name.';
    final state = AppScope.read(context);
    final lower = name.toLowerCase();
    final clashesBuiltIn = [...builtInCategories, ...builtInIncomeTypes]
        .any((c) => c.name.toLowerCase() == lower);
    final clashesMine = state.customCategories.any(
        (c) => c.id != widget.existing?.id && c.name.toLowerCase() == lower);
    if (clashesBuiltIn || clashesMine) return 'That name is already used.';
    return null;
  }

  /// Narrowing "Both" to one side drops the category from the other
  /// picker, and records already filed there fall back to "Other". Say so
  /// before it happens rather than letting labels change quietly.
  Future<bool> _confirmKindChange() async {
    final existing = widget.existing;
    if (existing == null || existing.kind == _kind) return true;
    final state = AppScope.read(context);
    final losing = <String>[];
    if (existing.kind.allowsExpense && !_kind.allowsExpense) {
      final n = state.expensesUsingCategory(existing.id);
      if (n > 0) losing.add('$n ${n == 1 ? 'expense' : 'expenses'}');
    }
    if (existing.kind.allowsIncome && !_kind.allowsIncome) {
      final n = state.incomesUsingCategory(existing.id);
      if (n > 0) losing.add('$n ${n == 1 ? 'income record' : 'income records'}');
    }
    if (losing.isEmpty) return true;
    return confirmAction(
      context,
      title: 'Change where this is used?',
      message: '${losing.join(' and ')} already use ${existing.name}. '
          'They will be kept but shown as "Other".',
      confirmLabel: 'Change',
    );
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final problem = _validate(name);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    if (!await _confirmKindChange() || !mounted) return;
    Navigator.of(context).pop(_EditorResult(
      name: name,
      iconKey: _iconKey,
      colorKey: _colorKey,
      kind: _kind,
    ));
  }

  Future<void> _delete() async {
    final existing = widget.existing!;
    final used = AppScope.read(context).recordsUsingCategory(existing.id);
    final ok = await confirmAction(
      context,
      title: 'Delete ${existing.name}?',
      message: used == 0
          ? 'This category will be removed.'
          : '$used ${used == 1 ? 'record uses' : 'records use'} this '
              'category. They will be kept and shown as "Other".',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    Navigator.of(context).pop(const _EditorResult.deleted());
  }

  @override
  Widget build(BuildContext context) {
    final swatch = swatchByKey(_colorKey);
    final previewName =
        _name.text.trim().isEmpty ? 'New category' : _name.text.trim();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TopBar(
              title: _editing ? 'Edit category' : 'New category',
              leading: const BackButtonSquare(close: true),
              trailing: _editing
                  ? SquareIconButton(
                      icon: Icons.delete_outline,
                      tooltip: 'Delete category',
                      fg: AppColors.red,
                      onTap: _delete,
                    )
                  : null,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                children: [
                  AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        IconBadge(
                          icon: categoryIcon(_iconKey),
                          fg: swatch.fg,
                          bg: swatch.bg,
                          size: 48,
                          radius: 15,
                          iconSize: 24,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(previewName,
                                  style: txt(15, weight: FontWeight.w600),
                                  overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 2),
                              Text('Preview',
                                  style:
                                      txt(12, color: AppColors.muted)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text('Name', style: txt(13, weight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _name,
                    autofocus: !_editing,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 24,
                    onChanged: (_) => setState(() => _error = null),
                    decoration: fieldDecoration(
                      'e.g. Groceries',
                      fill: AppColors.inputFill,
                    ).copyWith(counterText: ''),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 6),
                    Text(_error!, style: txt(12, color: AppColors.red)),
                  ],
                  const SizedBox(height: 18),
                  Text('Use it for', style: txt(13, weight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final k in CategoryKind.values) ...[
                        FilterPill(
                          label: k.label,
                          selected: _kind == k,
                          onTap: () => setState(() => _kind = k),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text('Icon', style: txt(13, weight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  AppCard(
                    padding: const EdgeInsets.all(12),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final entry in categoryIconLibrary.entries)
                          _IconChoice(
                            icon: entry.value,
                            selected: entry.key == _iconKey,
                            swatch: swatch,
                            onTap: () => setState(() => _iconKey = entry.key),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text('Colour', style: txt(13, weight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (final s in categorySwatches) ...[
                        _ColourChoice(
                          swatch: s,
                          selected: s.key == _colorKey,
                          onTap: () => setState(() => _colorKey = s.key),
                        ),
                        const SizedBox(width: 10),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: PrimaryButton(
                label: _editing ? 'Save changes' : 'Add category',
                onPressed: _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.icon,
    required this.selected,
    required this.swatch,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final CategorySwatch swatch;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        width: 46,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? swatch.bg : AppColors.inputFill,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected ? swatch.accent : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Icon(icon,
            size: 21, color: selected ? swatch.fg : AppColors.muted),
      ),
    );
  }
}

class _ColourChoice extends StatelessWidget {
  const _ColourChoice({
    required this.swatch,
    required this.selected,
    required this.onTap,
  });

  final CategorySwatch swatch;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: swatch.accent,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.ink : Colors.transparent,
            width: 2,
          ),
        ),
        child: selected
            ? const Icon(Icons.check, size: 16, color: Colors.white)
            : null,
      ),
    );
  }
}
