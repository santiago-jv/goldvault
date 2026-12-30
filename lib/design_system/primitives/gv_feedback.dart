import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/gold_theme.dart';
import 'gv_buttons.dart';
import 'gv_surfaces.dart';

enum GVToastTone { info, success, error, warning }

/// Captures a toast dispatcher before popping a route/sheet so undo actions still render cleanly.
void Function(
  String message, {
  GVToastTone tone,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration,
})
captureGVToastHandle(BuildContext context) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final colors = GVColors.of(context);
  return (
    String message, {
    GVToastTone tone = GVToastTone.info,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
  }) {
    showGVToastWithMessenger(
      messenger,
      colors,
      message,
      tone: tone,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
    );
  };
}

/// Displays a floating semantic toast safely via [ScaffoldMessenger.maybeOf].
void showGVToast(
  BuildContext context,
  String message, {
  GVToastTone tone = GVToastTone.info,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 3),
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  showGVToastWithMessenger(
    messenger,
    GVColors.of(context),
    message,
    tone: tone,
    actionLabel: actionLabel,
    onAction: onAction,
    duration: duration,
  );
}

/// Displays a floating semantic toast when a messenger handle must be captured before popping.
void showGVToastWithMessenger(
  ScaffoldMessengerState? messenger,
  GVColors c,
  String message, {
  GVToastTone tone = GVToastTone.info,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 3),
}) {
  if (messenger == null || !messenger.mounted) return;
  final (icon, tint) = switch (tone) {
    GVToastTone.success => (Icons.check_circle_rounded, c.green),
    GVToastTone.error => (Icons.error_outline_rounded, c.red),
    GVToastTone.warning => (Icons.warning_amber_rounded, c.amber),
    GVToastTone.info => (Icons.info_outline_rounded, c.toastFg),
  };
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: duration,
      content: Row(
        children: [
          Icon(icon, size: 17, color: tint),
          const SizedBox(width: GVSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: GVTxt.sm(c, weight: FontWeight.w500, color: c.toastFg),
            ),
          ),
        ],
      ),
      action: actionLabel != null && onAction != null
          ? SnackBarAction(label: actionLabel, textColor: c.toastFg, onPressed: onAction)
          : null,
    ),
  );
}

/// Unified empty-state surface with icon, message, optional subtitle, and optional CTA.
class GVEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool inCard;

  const GVEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.inCard = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final inner = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 32, color: c.tertiary),
        const SizedBox(height: GVSpacing.sm),
        Text(
          title,
          style: GVTxt.sm(c, weight: FontWeight.w500, color: c.mut),
          textAlign: TextAlign.center,
        ),
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: GVSpacing.xxs),
          Text(
            subtitle!,
            style: GVTxt.xs(c, color: c.tertiary),
            textAlign: TextAlign.center,
          ),
        ],
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: GVSpacing.md),
          GVPillButton(
            label: actionLabel!,
            variant: GVPillButtonVariant.secondary,
            fullWidth: false,
            compact: true,
            onPressed: onAction,
          ),
        ],
      ],
    );

    if (!inCard) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: GVSpacing.lg, vertical: GVSpacing.xl),
        child: Center(child: inner),
      );
    }

    return GVCard(
      padding: const EdgeInsets.symmetric(horizontal: GVSpacing.lg, vertical: GVSpacing.xxl),
      child: Center(child: inner),
    );
  }
}

/// Lightweight pulsing skeleton placeholder with zero external dependencies.
class GVSkeletonBox extends StatefulWidget {
  final double? width;
  final double height;
  final double radius;

  const GVSkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = GVRadius.control,
  });

  @override
  State<GVSkeletonBox> createState() => _GVSkeletonBoxState();
}

class _GVSkeletonBoxState extends State<GVSkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: c.card2,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      );
    }
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final alpha = 0.45 + 0.35 * _ctrl.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: c.card2.withValues(alpha: alpha),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}

/// Multi-row skeleton list placeholder for async sections.
class GVSkeleton extends StatelessWidget {
  final int rows;
  final double rowHeight;

  const GVSkeleton({super.key, this.rows = 3, this.rowHeight = 56});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < rows; i++) ...[
          if (i > 0) const SizedBox(height: GVSpacing.sm),
          GVSkeletonBox(height: rowHeight),
        ],
      ],
    );
  }
}

/// Compact sync recovery banner rendered when pending cloud writes or sync errors exist.
class GVSyncBanner extends StatelessWidget {
  final GoldVaultState state;

  const GVSyncBanner({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final count = state.pendingSyncCount;
    final message = !state.isOnline
        ? 'Sin conexión. Tus cambios se sincronizarán al volver.'
        : state.syncError ??
              (count == 1
                  ? 'Un cambio pendiente de sincronizar.'
                  : '$count cambios pendientes de sincronizar.');
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(GVSpacing.md, 8, GVSpacing.md, GVSpacing.xxs),
      padding: const EdgeInsets.symmetric(horizontal: GVSpacing.s14, vertical: 11),
      decoration: BoxDecoration(
        color: c.warningBg,
        borderRadius: BorderRadius.circular(GVRadius.control),
        border: Border.all(color: c.warningBorder),
      ),
      child: Row(
        children: [
          Icon(
            state.syncError != null ? Icons.sync_problem_rounded : Icons.cloud_upload_outlined,
            size: 18,
            color: c.amber,
          ),
          const SizedBox(width: GVSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: GVTxt.xs(c, color: c.txt, weight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: state.loadingCloud ? null : () => state.retrySync(),
            borderRadius: BorderRadius.circular(GVRadius.pill),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: GVSpacing.s12,
                vertical: GVSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: c.amber.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(GVRadius.pill),
              ),
              child: state.loadingCloud
                  ? SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(c.amber),
                      ),
                    )
                  : Text(
                      'Reintentar',
                      style: GVTxt.xs(c, color: c.amber, weight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
