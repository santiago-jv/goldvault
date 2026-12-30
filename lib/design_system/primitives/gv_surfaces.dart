import 'package:flutter/material.dart';

import '../../theme/gold_theme.dart';

/// Elevated Apple Bento card surface with subtle hairline border and soft shadow.
class GVCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final Color? color;
  final Color? borderColor;
  final bool anodized;
  final VoidCallback? onTap;
  final String? semanticLabel;

  const GVCard({
    super.key,
    required this.child,
    this.padding = GVSpacing.cardPadding,
    this.margin,
    this.radius = GVRadius.bento,
    this.color,
    this.borderColor,
    this.anodized = false,
    this.onTap,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final decoration = anodized
        ? BoxDecoration(
            gradient: LinearGradient(
              colors: [c.anodizedTop, c.anodizedMid, c.anodizedBottom],
              stops: const [0.0, 0.55, 1.0],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: borderColor ?? c.anodizedBorder, width: 1),
            boxShadow: c.anodizedShadow,
          )
        : BoxDecoration(
            color: color ?? c.card,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: borderColor ?? c.line, width: 1),
            boxShadow: c.cardShadow,
          );

    final content = Container(
      margin: margin,
      decoration: decoration,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Material(
          color: Colors.transparent,
          child: onTap != null
              ? InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(radius),
                  focusColor: c.focusRing.withValues(alpha: 0.16),
                  hoverColor: c.hoverOverlay,
                  child: Padding(padding: padding, child: child),
                )
              : Padding(padding: padding, child: child),
        ),
      ),
    );

    if (semanticLabel != null) {
      return Semantics(button: onTap != null, label: semanticLabel, child: content);
    }
    return content;
  }
}

/// Squircle icon container matching Apple Settings / Portfolio Bento icon tiles.
class GVSquircleIcon extends StatelessWidget {
  final Widget child;
  final double size;
  final Color? backgroundColor;
  final Color? borderColor;
  final double radius;

  const GVSquircleIcon({
    super.key,
    required this.child,
    this.size = 42,
    this.backgroundColor,
    this.borderColor,
    this.radius = GVRadius.squircle,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: backgroundColor ?? c.card2,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? c.line),
      ),
      child: child,
    );
  }
}

/// Subtle pill badge for bank tags, statuses, and metadata.
class GVPillBadge extends StatelessWidget {
  final String label;
  final Color? color;
  final Color? backgroundColor;
  final IconData? icon;

  const GVPillBadge({super.key, required this.label, this.color, this.backgroundColor, this.icon});

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final fg = color ?? c.acc;
    final bg = backgroundColor ?? fg.withValues(alpha: c.isDark ? 0.16 : 0.11);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(GVRadius.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: fg),
            const SizedBox(width: GVSpacing.xxs),
          ],
          Flexible(
            child: Text(
              label,
              style: GVTxt.xs2(
                c,
                color: fg,
                weight: FontWeight.w600,
                letterSpacing: 0,
                tabular: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Apple-style section heading with optional uppercase eyebrow and trailing action.
class GVSectionHeader extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final Widget? trailing;

  const GVSectionHeader({super.key, required this.title, this.eyebrow, this.trailing});

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                Text(
                  eyebrow!.toUpperCase(),
                  style: GVTxt.xs2(
                    c,
                    color: c.tertiary,
                    weight: FontWeight.w600,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 2),
              ],
              Text(title, style: GVTxt.h3(c)),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

/// Unified list/settings row with optional leading icon, subtitle, and trailing widget/chevron.
class GVListRow extends StatelessWidget {
  final IconData? icon;
  final Color? iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool surface;
  final EdgeInsetsGeometry? padding;

  const GVListRow({
    super.key,
    this.icon,
    this.iconColor,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.surface = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final inner = Padding(
      padding:
          padding ??
          (surface
              ? const EdgeInsets.symmetric(horizontal: GVSpacing.s14, vertical: GVSpacing.s12)
              : const EdgeInsets.symmetric(vertical: GVSpacing.xxs)),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 17, color: iconColor ?? c.mut),
            const SizedBox(width: GVSpacing.sm),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GVTxt.sm(c, weight: FontWeight.w600, color: c.txt),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: GVTxt.xs(c, color: c.mut)),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: GVSpacing.sm),
            trailing!,
          ] else if (onTap != null) ...[
            const SizedBox(width: GVSpacing.sm),
            Icon(Icons.chevron_right_rounded, size: 18, color: c.mut),
          ],
        ],
      ),
    );

    if (surface) {
      return GVCard(
        radius: GVRadius.control,
        color: c.card2,
        padding: EdgeInsets.zero,
        onTap: onTap,
        semanticLabel: onTap != null ? title : null,
        child: inner,
      );
    }

    if (onTap == null) return inner;
    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(GVRadius.control),
        child: inner,
      ),
    );
  }
}

/// Unified adaptive toggle row eliminating raw Switch vs Switch.adaptive drift.
class GVToggleRow extends StatelessWidget {
  final IconData? icon;
  final Color? iconColor;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeTrackColor;

  const GVToggleRow({
    super.key,
    this.icon,
    this.iconColor,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.activeTrackColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    return Semantics(
      toggled: value,
      label: title,
      child: GVListRow(
        icon: icon,
        iconColor: iconColor,
        title: title,
        subtitle: subtitle,
        trailing: Switch.adaptive(
          value: value,
          activeTrackColor: activeTrackColor ?? c.acc,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
