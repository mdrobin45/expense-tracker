import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../theme.dart';
import 'common.dart';

final amountInputFormatters = <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
];

ShapeBorder get _dialogShape =>
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(22));

/// Asks for a single line of text. Returns null when cancelled.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  String initial = '',
  String hint = '',
  String? prefixText,
  String? helper,
  TextInputType? keyboardType,
  List<TextInputFormatter>? formatters,
  String confirmLabel = 'Save',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _TextPromptDialog(
      title: title,
      initial: initial,
      hint: hint,
      prefixText: prefixText,
      helper: helper,
      keyboardType: keyboardType,
      formatters: formatters,
      confirmLabel: confirmLabel,
    ),
  );
}

/// Asks for an amount. Returns cents, or null when cancelled / invalid.
Future<int?> promptAmount(
  BuildContext context, {
  required String title,
  required int initialCents,
  required String symbol,
  String? helper,
}) async {
  final text = await promptText(
    context,
    title: title,
    initial: initialCents > 0 ? centsToInput(initialCents) : '',
    hint: '0.00',
    prefixText: symbol,
    helper: helper,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    formatters: amountInputFormatters,
  );
  if (text == null) return null;
  return parseCents(text) ?? 0;
}

class _TextPromptDialog extends StatefulWidget {
  const _TextPromptDialog({
    required this.title,
    required this.initial,
    required this.hint,
    required this.confirmLabel,
    this.prefixText,
    this.helper,
    this.keyboardType,
    this.formatters,
  });

  final String title;
  final String initial;
  final String hint;
  final String confirmLabel;
  final String? prefixText;
  final String? helper;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;

  @override
  State<_TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<_TextPromptDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: _dialogShape,
      title: Text(widget.title, style: txt(17, weight: FontWeight.w600)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: widget.keyboardType,
            inputFormatters: widget.formatters,
            onSubmitted: (_) => _submit(),
            decoration: fieldDecoration(
              widget.hint,
              fill: AppColors.inputFill,
              prefixText: widget.prefixText,
            ),
          ),
          if (widget.helper != null) ...[
            const SizedBox(height: 8),
            Text(widget.helper!, style: txt(12, color: AppColors.muted)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: _dialogShape,
      title: Text(title, style: txt(17, weight: FontWeight.w600)),
      content: Text(message, style: txt(14, color: AppColors.muted)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: AppColors.red)
              : null,
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}

class SheetOption<T> {
  const SheetOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.leading,
    this.selected = false,
  });

  final T value;
  final String label;
  final String? subtitle;
  final Widget? leading;
  final bool selected;
}

/// Bottom sheet with a list of choices. Returns the chosen value.
Future<T?> showOptionsSheet<T>(
  BuildContext context, {
  required String title,
  required List<SheetOption<T>> options,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.white,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(title, style: txt(16, weight: FontWeight.w600)),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  for (final o in options)
                    ListTile(
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 20),
                      leading: o.leading,
                      title: Text(o.label,
                          style: txt(14, weight: FontWeight.w600)),
                      subtitle: o.subtitle == null
                          ? null
                          : Text(o.subtitle!,
                              style: txt(12, color: AppColors.muted)),
                      trailing: o.selected
                          ? const Icon(Icons.check, color: AppColors.primary)
                          : null,
                      onTap: () => Navigator.of(ctx).pop(o.value),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

void showSnack(BuildContext context, String message,
    {String? actionLabel, VoidCallback? onAction}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      action: actionLabel == null
          ? null
          : SnackBarAction(
              label: actionLabel,
              textColor: AppColors.greenBright,
              onPressed: onAction ?? () {},
            ),
    ),
  );
}

/// Copies text to the clipboard and confirms with a snack bar.
Future<void> copyToClipboard(
    BuildContext context, String text, String message) async {
  final messenger = ScaffoldMessenger.of(context);
  await Clipboard.setData(ClipboardData(text: text));
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

/// Compact icon tile for bottom-sheet options.
Widget badgeFor(IconData icon, Color fg, Color bg) =>
    IconBadge(icon: icon, fg: fg, bg: bg, size: 36, iconSize: 18);
