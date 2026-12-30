import 'package:flutter/material.dart';

import '../../theme/gold_theme.dart';
import '../../widgets/gv_motion.dart';

/// Canonical modal bottom-sheet launcher enforcing uniform drag handle, radius,
/// max width, safe area, and reduced-motion behavior across GoldVault.
Future<T?> showGVSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool showDragHandle = true,
  bool useCardSurface = true,
  double maxWidth = 520,
}) {
  final c = GVColors.of(context);
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    showDragHandle: useCardSurface ? showDragHandle : false,
    backgroundColor: useCardSurface ? c.card : Colors.transparent,
    constraints: BoxConstraints(maxWidth: maxWidth),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(GVRadius.sheet)),
    ),
    sheetAnimationStyle: reduceMotion
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: GVMotion.medium,
            reverseDuration: Duration(milliseconds: 210),
            curve: GVMotion.standard,
            reverseCurve: Curves.easeInCubic,
          ),
    builder: builder,
  );
}

/// Optional standard layout shell for sheets opened via [showGVSheet].
class GVSheetContainer extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final bool showHandle;
  final bool withSurface;
  final double maxWidth;
  final double? maxHeightFactor;
  final EdgeInsetsGeometry? padding;

  const GVSheetContainer({
    super.key,
    this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.showHandle = false,
    this.withSurface = false,
    this.maxWidth = 520,
    this.maxHeightFactor,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final resolvedPadding =
        padding ??
        EdgeInsets.fromLTRB(
          GVSpacing.lg,
          showHandle ? GVSpacing.s12 : 0,
          GVSpacing.lg,
          bottomInset + GVSpacing.s24,
        );

    final body = SingleChildScrollView(
      padding: resolvedPadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHandle)
            Center(
              child: Container(
                width: 38,
                height: 4.5,
                margin: const EdgeInsets.only(bottom: GVSpacing.md),
                decoration: BoxDecoration(
                  color: c.lineStrong,
                  borderRadius: BorderRadius.circular(GVRadius.pill),
                ),
              ),
            ),
          if (title != null || trailing != null) ...[
            Row(
              children: [
                if (title != null) Expanded(child: Text(title!, style: GVTxt.h2(c))),
                ?trailing,
              ],
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: GVSpacing.xxs),
              Text(subtitle!, style: GVTxt.sm(c, color: c.mut)),
            ],
            const SizedBox(height: GVSpacing.md),
          ],
          child,
        ],
      ),
    );

    final content = maxHeightFactor != null
        ? ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth,
              maxHeight: MediaQuery.sizeOf(context).height * maxHeightFactor!,
            ),
            child: body,
          )
        : ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: body,
          );

    if (!withSurface) return SafeArea(top: false, child: content);

    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(GVRadius.sheet)),
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: SafeArea(top: false, child: content),
    );
  }
}
