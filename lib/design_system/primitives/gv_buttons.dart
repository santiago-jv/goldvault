import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../theme/gold_theme.dart';
import '../../widgets/gv_motion.dart';

enum GVPillButtonVariant { primary, dark, secondary, danger }

/// Full-capsule Apple-style button with tactile spring feedback and keyboard focus ring.
class GVPillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final GVPillButtonVariant variant;
  final Widget? leading;
  final bool fullWidth;
  final bool compact;

  const GVPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = GVPillButtonVariant.primary,
    this.leading,
    this.fullWidth = true,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final Color bg;
    final Color fg;
    final Color? border;

    switch (variant) {
      case GVPillButtonVariant.primary:
        bg = c.acc;
        fg = c.ink;
        border = null;
      case GVPillButtonVariant.dark:
        bg = c.darkButtonBg;
        fg = c.darkButtonFg;
        border = null;
      case GVPillButtonVariant.secondary:
        bg = c.card2;
        fg = c.txt;
        border = c.line;
      case GVPillButtonVariant.danger:
        bg = c.negativeBg;
        fg = c.red;
        border = c.negativeBorder;
    }

    final button = Material(
      color: onPressed == null ? bg.withValues(alpha: 0.45) : bg,
      shape: StadiumBorder(side: border != null ? BorderSide(color: border) : BorderSide.none),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: compact ? 38 : 48),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? GVSpacing.md : GVSpacing.lg + 2,
            vertical: compact ? GVSpacing.sm : GVSpacing.s14,
          ),
          child: Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 8)],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style:
                      (compact
                              ? GVTxt.sm(c, weight: FontWeight.w600, color: fg)
                              : GVTxt.body(c, weight: FontWeight.w600, color: fg))
                          .copyWith(letterSpacing: -0.15),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final interactive = Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      child: GVSpringTap(
        enabled: onPressed != null,
        onTap: onPressed,
        pressedScale: 0.97,
        haptic: true,
        focusBorderRadius: GVRadius.pill,
        child: button,
      ),
    );
    return fullWidth ? SizedBox(width: double.infinity, child: interactive) : interactive;
  }
}

enum GVChipVariant { choice, filter, tag }

/// Unified capsule chip primitive replacing raw Material ChoiceChip, Chip, and private pills.
class GVChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onDeleted;
  final IconData? leadingIcon;
  final Color? accentColor;
  final GVChipVariant variant;
  final bool compact;

  const GVChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.onDeleted,
    this.leadingIcon,
    this.accentColor,
    this.variant = GVChipVariant.choice,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final accent = accentColor ?? c.acc;

    final Color bg;
    final Color fg;
    final Color border;
    switch (variant) {
      case GVChipVariant.filter:
        bg = selected ? accent : c.card;
        fg = selected ? (accentColor != null ? Colors.white : c.ink) : c.txt;
        border = selected ? accent : c.line;
      case GVChipVariant.choice:
        bg = selected ? accent.withValues(alpha: c.isDark ? 0.18 : 0.12) : c.card2;
        fg = selected ? c.txt : c.mut;
        border = selected ? accent : c.line;
      case GVChipVariant.tag:
        bg = c.card2;
        fg = c.txt;
        border = c.line;
    }

    final padH = compact ? 11.0 : GVSpacing.s14;
    final padV = compact ? 6.0 : 8.0;

    final chipBody = AnimatedContainer(
      duration: reduceMotion ? Duration.zero : GVMotion.fast,
      padding: EdgeInsets.only(
        left: padH,
        right: onDeleted != null ? 6 : padH,
        top: padV,
        bottom: padV,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(GVRadius.pill),
        border: Border.all(
          color: border,
          width: selected && variant == GVChipVariant.choice ? 1.3 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leadingIcon != null) ...[
            Icon(leadingIcon, size: compact ? 13 : 14, color: fg),
            const SizedBox(width: GVSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (compact
                  ? GVTxt.xs(c, weight: selected ? FontWeight.w700 : FontWeight.w500, color: fg)
                  : GVTxt.sm(c, weight: selected ? FontWeight.w600 : FontWeight.w500, color: fg)),
            ),
          ),
          if (onDeleted != null) ...[
            const SizedBox(width: GVSpacing.xxs),
            Tooltip(
              message: 'Quitar $label',
              child: InkWell(
                onTap: onDeleted,
                borderRadius: BorderRadius.circular(GVRadius.pill),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(Icons.close_rounded, size: 14, color: c.mut),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) {
      return Semantics(label: label, child: chipBody);
    }

    return Semantics(
      button: true,
      selected: variant != GVChipVariant.tag ? selected : null,
      label: label,
      child: GVSpringTap(
        onTap: onTap,
        pressedScale: 0.95,
        haptic: true,
        focusBorderRadius: GVRadius.pill,
        child: chipBody,
      ),
    );
  }
}

/// iOS-inspired segmented control with elevated sliding thumb and accessible roles.
class GVSegmentedControl<T> extends StatelessWidget {
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T> onChanged;
  final bool compact;

  const GVSegmentedControl({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final selectedIdx = items.indexWhere((e) => e.$1 == value).clamp(0, items.length - 1);

    if (compact) {
      return Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: c.card2,
          borderRadius: BorderRadius.circular(GVRadius.control),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: items.map((entry) {
            final selected = entry.$1 == value;
            return Semantics(
              button: true,
              selected: selected,
              label: entry.$2,
              child: GVSpringTap(
                onTap: () => onChanged(entry.$1),
                pressedScale: 0.96,
                focusBorderRadius: GVRadius.control - 2,
                child: AnimatedContainer(
                  duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
                  curve: GVMotion.standard,
                  padding: const EdgeInsets.symmetric(
                    horizontal: GVSpacing.s14,
                    vertical: GVSpacing.xs,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? (c.isDark ? c.acc : c.card) : Colors.transparent,
                    borderRadius: BorderRadius.circular(GVRadius.control - 2),
                  ),
                  child: Text(
                    entry.$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GVTxt.xs(
                      c,
                      weight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? (c.isDark ? c.ink : c.txt) : c.mut,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
    }

    // Full-width iOS-style sliding thumb segmented control
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.card2,
        borderRadius: BorderRadius.circular(GVRadius.control),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = items.length;
          final slotWidth = constraints.maxWidth / count;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 260),
                curve: GVMotion.standard,
                left: selectedIdx * slotWidth,
                top: 0,
                bottom: 0,
                width: slotWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.isDark ? c.acc : c.card,
                    borderRadius: BorderRadius.circular(GVRadius.control - 2),
                    boxShadow: c.segmentThumbShadow,
                  ),
                ),
              ),
              Row(
                children: items.map((entry) {
                  final selected = entry.$1 == value;
                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: selected,
                      label: entry.$2,
                      child: GVSpringTap(
                        onTap: () => onChanged(entry.$1),
                        pressedScale: 0.97,
                        focusBorderRadius: GVRadius.control - 2,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: GVSpacing.sm,
                            vertical: 7,
                          ),
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: reduceMotion ? Duration.zero : GVMotion.fast,
                              curve: GVMotion.standard,
                              style: GVTxt.xs(
                                c,
                                weight: selected ? FontWeight.w600 : FontWeight.w500,
                                color: selected ? (c.isDark ? c.ink : c.txt) : c.mut,
                              ),
                              child: Text(entry.$2, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Compact capsule month selector (`< Nov 2026 >`) with accessible chevron labels.
class GVMonthStepper extends StatelessWidget {
  final String ym;
  final ValueChanged<int> onShift;

  const GVMonthStepper({super.key, required this.ym, required this.onShift});

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: GVSpacing.xxs, vertical: 3),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(GVRadius.pill),
        border: Border.all(color: c.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _stepBtn(c, Icons.chevron_left_rounded, 'Mes anterior', () => onShift(-1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: GVSpacing.xs),
            child: AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.18),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: Text(
                monthShortLabel(ym),
                key: ValueKey<String>(ym),
                style: GVTxt.xs(c, weight: FontWeight.w600, color: c.txt, tabular: true),
              ),
            ),
          ),
          _stepBtn(c, Icons.chevron_right_rounded, 'Mes siguiente', () => onShift(1)),
        ],
      ),
    );
  }

  Widget _stepBtn(GVColors c, IconData icon, String semanticLabel, VoidCallback onTap) {
    return Tooltip(
      message: semanticLabel,
      child: Semantics(
        button: true,
        label: semanticLabel,
        child: GVSpringTap(
          onTap: onTap,
          pressedScale: 0.88,
          haptic: true,
          focusBorderRadius: GVRadius.pill,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            child: Center(child: Icon(icon, size: 17, color: c.mut)),
          ),
        ),
      ),
    );
  }
}
