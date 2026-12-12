import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// White rounded card with the hairline border used across the designs.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.color = Colors.white,
    this.bordered = true,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final bool bordered;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: bordered
            ? const BorderSide(color: AppColors.border)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.fg,
    required this.bg,
    this.size = 38,
    this.radius = 12,
    this.iconSize = 19,
  });

  final IconData icon;
  final Color fg;
  final Color bg;
  final double size;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, size: iconSize, color: fg),
    );
  }
}

class ProgressBar extends StatelessWidget {
  const ProgressBar({
    super.key,
    required this.value,
    required this.color,
    this.track = AppColors.track,
    this.height = 8,
  });

  final double value;
  final Color color;
  final Color track;
  final double height;

  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: track),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: v,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The 42×42 rounded square buttons in the screen headers.
class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.bg = Colors.white,
    this.fg = AppColors.ink,
    this.size = 42,
    this.radius = 14,
    this.iconSize = 20,
    this.bordered = true,
    this.badge = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final Color bg;
  final Color fg;
  final double size;
  final double radius;
  final double iconSize;
  final bool bordered;

  /// Shows a small red dot (e.g. unread alerts).
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bg,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: bordered
              ? const BorderSide(color: AppColors.border)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, size: iconSize, color: fg),
                if (badge)
                  Positioned(
                    top: 10,
                    right: 11,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: bg, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Space under the fixed header at the top of each screen, so scrolling
/// content doesn't run right up against it.
const double headerBottomGap = 12;

/// Centered title with optional leading / trailing 42px buttons.
class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.title, this.leading, this.trailing});

  final String title;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, headerBottomGap),
      child: SizedBox(
        height: 42,
        child: Row(
          children: [
            leading ?? const SizedBox(width: 42),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: txt(16, weight: FontWeight.w600),
              ),
            ),
            trailing ?? const SizedBox(width: 42),
          ],
        ),
      ),
    );
  }
}

class BackButtonSquare extends StatelessWidget {
  const BackButtonSquare({super.key, this.close = false});
  final bool close;

  @override
  Widget build(BuildContext context) {
    return SquareIconButton(
      icon: close ? Icons.close : Icons.arrow_back,
      tooltip: close ? 'Close' : 'Back',
      onTap: () => Navigator.of(context).maybePop(),
    );
  }
}

/// Large left-aligned title used on tab screens.
class PageTitle extends StatelessWidget {
  const PageTitle({super.key, required this.title, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, headerBottomGap),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: txt(22, weight: FontWeight.w700, spacing: -0.4),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
    this.trailing,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: txt(15, weight: FontWeight.w600)),
        ),
        if (trailing != null) trailing!,
        if (action != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                action!,
                style: txt(12,
                    weight: FontWeight.w600, color: AppColors.primary),
              ),
            ),
          ),
      ],
    );
  }
}

/// Card that separates its rows with hairline dividers.
class ListCard extends StatelessWidget {
  const ListCard({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: padding,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: AppColors.divider),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// A transaction row: icon tile, title, subtitle and amount.
class TxRow extends StatelessWidget {
  const TxRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.amount,
    this.icon,
    this.fg = AppColors.primary,
    this.bg = AppColors.avatarBg,
    this.amountColor = AppColors.ink,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String amount;
  final IconData? icon;
  final Color fg;
  final Color bg;
  final Color amountColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            if (icon != null) ...[
              IconBadge(icon: icon!, fg: fg, bg: bg),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: txt(14, weight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: txt(12, color: AppColors.muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(amount,
                style: txt(14, weight: FontWeight.w600, color: amountColor)),
          ],
        ),
      ),
    );
  }
}

/// Wraps a row so it can be swiped left to delete.
class SwipeToDelete extends StatelessWidget {
  const SwipeToDelete({
    super.key,
    required this.id,
    required this.onDelete,
    required this.child,
  });

  final String id;
  final VoidCallback onDelete;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey('dismiss-$id'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        color: AppColors.redSoft,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete_outline, color: AppColors.red),
      ),
      child: child,
    );
  }
}

/// Simple vertical bar chart with month / week labels.
class MiniBarChart extends StatelessWidget {
  const MiniBarChart({
    super.key,
    required this.values,
    required this.labels,
    required this.highlight,
    required this.color,
    this.height = 104,
    this.barWidth = 30,
    this.tooltips,
  });

  final List<int> values;
  final List<String> labels;
  final int highlight;
  final Color color;
  final double height;
  final double barWidth;
  final List<String>? tooltips;

  Widget _bar(int i, int maxV) {
    final bar = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: barWidth,
      height: maxV == 0 ? 6.0 : math.max(6.0, height * values[i] / maxV),
      decoration: BoxDecoration(
        color: i == highlight ? color : AppColors.barIdle,
        borderRadius: BorderRadius.circular(10),
      ),
    );
    final tips = tooltips;
    if (tips == null) return bar;
    return Tooltip(
      message: tips[i],
      triggerMode: TooltipTriggerMode.tap,
      child: bar,
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<int>(0, math.max);
    return Column(
      children: [
        SizedBox(
          height: height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < values.length; i++) _bar(i, maxV),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < labels.length; i++)
              SizedBox(
                width: barWidth,
                child: Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: i == highlight
                      ? txt(11, weight: FontWeight.w600)
                      : txt(11, color: AppColors.muted),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// iOS-style switch from the designs (48×28).
class PillSwitch extends StatelessWidget {
  const PillSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = AppColors.primary,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      toggled: value,
      button: true,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 48,
          height: 28,
          padding: const EdgeInsets.all(3),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: value ? activeColor : AppColors.switchOff,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = AppColors.primary,
    this.shadow = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: enabled && shadow
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.28),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          disabledBackgroundColor: color.withValues(alpha: 0.4),
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: txt(16, weight: FontWeight.w600, color: Colors.white),
        ),
        child: Text(label),
      ),
    );
  }
}

/// Category filter pill on the Expenses screen.
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Shown before the label, e.g. a category's icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final shape = StadiumBorder(
      side: selected
          ? BorderSide.none
          : const BorderSide(color: AppColors.border),
    );
    return Material(
      color: selected ? AppColors.primary : Colors.white,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon,
                    size: 13,
                    color: selected ? Colors.white : AppColors.muted),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: txt(12,
                    weight: FontWeight.w600,
                    color: selected ? Colors.white : AppColors.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "● Food & Drink ⌄" style selector chips on the add screens.
class SelectorChip extends StatelessWidget {
  const SelectorChip({
    super.key,
    required this.label,
    required this.onTap,
    this.dotColor,
  });

  final String label;
  final VoidCallback onTap;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    const shape = StadiumBorder(side: BorderSide(color: AppColors.border));
    return Material(
      color: Colors.white,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: SizedBox(
          height: 40,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dotColor != null) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration:
                        BoxDecoration(color: dotColor, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(label, style: txt(13, weight: FontWeight.w600)),
                const SizedBox(width: 6),
                const Icon(Icons.keyboard_arrow_down,
                    size: 16, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small rounded label, e.g. "6 categories".
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.fg = AppColors.primary,
    this.bg = AppColors.primarySoft,
    this.onTap,
  });

  final String label;
  final Color fg;
  final Color bg;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: txt(11, weight: FontWeight.w600, color: fg)),
    );
    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, child: content);
  }
}

class EmptyHint extends StatelessWidget {
  const EmptyHint({super.key, required this.text, this.icon = Icons.inbox});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      child: Column(
        children: [
          Icon(icon, color: AppColors.muted, size: 26),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: txt(13, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class CheckRow extends StatelessWidget {
  const CheckRow({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.color = AppColors.primary,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: value,
                activeColor: color,
                onChanged: (v) => onChanged(v ?? false),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(child: Text(label, style: txt(13, height: 1.4))),
          ],
        ),
      ),
    );
  }
}

/// Info banner (lavender) used on the add-expense and delete screens.
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.text,
    this.icon = Icons.info_outline,
  });

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: txt(12, color: AppColors.primaryDeep, height: 1.5)),
          ),
        ],
      ),
    );
  }
}

/// Number pad used to enter amounts.
class AmountKeypad extends StatelessWidget {
  const AmountKeypad({super.key, required this.onKey});

  final ValueChanged<String> onKey;

  static const _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['.', '0', 'back'],
  ];

  @override
  Widget build(BuildContext context) {
    final keyHeight = MediaQuery.sizeOf(context).height < 720 ? 48.0 : 58.0;
    return Column(
      children: [
        for (var r = 0; r < _rows.length; r++)
          Padding(
            padding: EdgeInsets.only(top: r == 0 ? 0 : 10),
            child: Row(
              children: [
                for (var c = 0; c < 3; c++) ...[
                  if (c > 0) const SizedBox(width: 10),
                  Expanded(
                    child: _Key(
                      value: _rows[r][c],
                      height: keyHeight,
                      onTap: () => onKey(_rows[r][c]),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.value, required this.height, required this.onTap});

  final String value;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Center(
            child: value == 'back'
                ? const Icon(Icons.backspace_outlined,
                    size: 22,
                    color: AppColors.ink,
                    semanticLabel: 'Delete last digit')
                : Text(value, style: txt(24, weight: FontWeight.w600)),
          ),
        ),
      ),
    );
  }
}

/// "↓ 5.7% vs November" label. For spending a drop is good (green);
/// for income a rise is good.
class ChangeLabel extends StatelessWidget {
  const ChangeLabel({
    super.key,
    required this.current,
    required this.previous,
    required this.previousName,
    this.higherIsGood = false,
  });

  final int current;
  final int previous;
  final String previousName;
  final bool higherIsGood;

  @override
  Widget build(BuildContext context) {
    if (previous == 0) {
      return Text('No data for $previousName',
          style: txt(12, color: AppColors.muted));
    }
    final pct = (current - previous) / previous * 100;
    final up = pct > 0;
    final good = pct == 0 || (up == higherIsGood);
    return Text(
      '${up ? '↑' : '↓'} ${pct.abs().toStringAsFixed(1)}% vs $previousName',
      style: txt(12,
          weight: FontWeight.w600,
          color: good ? AppColors.greenText : AppColors.red),
    );
  }
}

/// Small square button for month navigation.
class MonthArrow extends StatelessWidget {
  const MonthArrow({
    super.key,
    required this.next,
    required this.onTap,
    this.size = 32,
    this.filled = true,
  });

  final bool next;
  final VoidCallback? onTap;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return SquareIconButton(
      icon: next ? Icons.chevron_right : Icons.chevron_left,
      tooltip: next ? 'Next month' : 'Previous month',
      onTap: onTap,
      size: size,
      radius: size < 36 ? 10 : 12,
      bg: filled ? AppColors.softButton : Colors.white,
      bordered: !filled,
      fg: onTap == null ? AppColors.switchOff : AppColors.ink,
    );
  }
}
