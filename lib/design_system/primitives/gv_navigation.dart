import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/gold_theme.dart';
import '../../widgets/gv_motion.dart';
import 'gv_feedback.dart';
import 'gv_surfaces.dart';

/// Apple Wallet-style movement row designed to live inside a grouped `GVCard`.
class GVMovementRow extends StatelessWidget {
  final GoldVaultState state;
  final MovementModel movement;
  final VoidCallback onTap;
  final bool showDivider;

  const GVMovementRow({
    super.key,
    required this.state,
    required this.movement,
    required this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final mType = movement.typeEnum;
    final mStatus = movement.statusEnum;
    final isInc = mType == MovementType.income;
    final isSav = mType == MovementType.saving;
    final isTransfer = mType == MovementType.transfer;
    final isAdjustment = mType == MovementType.adjustment;
    final isCardPay = mType == MovementType.cardPayment;
    final isLoanPay = mType == MovementType.loanPayment;

    final Color amtColor;
    final String sign;
    final String sub;
    final Color iconBg;
    final Color iconBorder;
    final Widget iconWidget;

    if (isInc) {
      amtColor = c.green;
      sign = '+';
      sub = movement.source ?? 'Ingreso';
      iconBg = c.positiveBg;
      iconBorder = c.positiveBorder;
      iconWidget = Icon(Icons.south_west_rounded, size: 18, color: c.green);
    } else if (isSav) {
      amtColor = c.blue;
      sign = '−';
      sub = state.goalName(movement.goalId).isNotEmpty ? state.goalName(movement.goalId) : 'Ahorro';
      iconBg = c.infoBg;
      iconBorder = c.infoBorder;
      iconWidget = Icon(Icons.savings_outlined, size: 18, color: c.blue);
    } else if (isTransfer) {
      amtColor = c.blue;
      sign = '⇄ ';
      sub = 'Transferencia';
      iconBg = c.infoBg;
      iconBorder = c.infoBorder;
      iconWidget = Icon(Icons.swap_horiz_rounded, size: 18, color: c.blue);
    } else if (isAdjustment) {
      final signed = movement.signedAmount;
      amtColor = signed == null ? c.mut : (signed > 0 ? c.green : (signed < 0 ? c.txt : c.mut));
      sign = '';
      sub = 'Ajuste de saldo';
      iconBg = c.card2;
      iconBorder = c.line;
      iconWidget = Icon(Icons.tune_rounded, size: 18, color: c.mut);
    } else if (isCardPay) {
      amtColor = c.acc;
      sign = '→ ';
      sub = 'Pago tarjeta';
      iconBg = c.accentBg;
      iconBorder = c.accentBorder;
      iconWidget = Icon(Icons.credit_card_rounded, size: 18, color: c.acc);
    } else if (isLoanPay) {
      amtColor = c.acc;
      sign = '→ ';
      sub = 'Pago préstamo';
      iconBg = c.accentBg;
      iconBorder = c.accentBorder;
      iconWidget = Icon(Icons.account_balance_rounded, size: 18, color: c.acc);
    } else {
      final catCol = categoryColor(movement.category, c);
      amtColor = c.txt;
      sign = '−';
      sub = movement.category ?? 'Otros';
      iconBg = catCol.withValues(alpha: c.isDark ? 0.14 : 0.10);
      iconBorder = catCol.withValues(alpha: c.isDark ? 0.26 : 0.20);
      iconWidget = Icon(categoryIconData(movement.category), size: 18, color: catCol);
    }

    final showStatusBadge = !isInc || !mStatus.isPaid;
    final statusLabel = mStatus.labelEs;
    final statusColor = switch (mStatus) {
      MovementStatus.paid => c.green,
      MovementStatus.planned => c.blue,
      MovementStatus.cancelled => c.mut,
      MovementStatus.pending => c.amber,
    };

    final displayTitle = movement.desc.isNotEmpty ? movement.desc : sub;
    final displayAmt = isAdjustment
        ? formatAdjustmentAmount(movement)
        : '$sign${formatMoney(movement.amount)}';

    final rowContent = Semantics(
      button: true,
      label: '$displayTitle, $displayAmt, $statusLabel',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(GVRadius.md),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: GVSpacing.s12,
                horizontal: GVSpacing.xxs,
              ),
              child: Row(
                children: [
                  GVSquircleIcon(
                    size: 40,
                    backgroundColor: iconBg,
                    borderColor: iconBorder,
                    child: iconWidget,
                  ),
                  const SizedBox(width: GVSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayTitle,
                          style: GVTxt.body(c, weight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Builder(
                          builder: (_) {
                            final isCard = movement.paymentMethodEnum == PaymentMethod.creditCard;
                            final meta = <String>[
                              if (movement.desc.isNotEmpty) sub,
                              if (movement.account != null && movement.account!.isNotEmpty)
                                movement.account!,
                              if (isSav && movement.source != null && movement.source!.isNotEmpty)
                                '→ ${movement.source!}',
                              if (movement.fx != null) 'US\$${movement.fx!.amount}',
                            ].join(' · ');
                            return Row(
                              children: [
                                if (isCard) ...[
                                  Icon(Icons.credit_card_outlined, size: 13, color: c.mut),
                                  const SizedBox(width: GVSpacing.xxs),
                                ],
                                if (meta.isNotEmpty)
                                  Flexible(
                                    child: Text(
                                      meta,
                                      style: GVTxt.xs(c),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                if (movement.autoBank != null && movement.autoBank!.isNotEmpty) ...[
                                  if (meta.isNotEmpty) const SizedBox(width: GVSpacing.xs),
                                  Flexible(child: GVPillBadge(label: '⚡ ${movement.autoBank!}')),
                                ],
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: GVSpacing.sm),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: (MediaQuery.sizeOf(context).width * 0.43).clamp(120, 220),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            displayAmt,
                            style: GVTxt.body(
                              c,
                              weight: FontWeight.w600,
                              color: amtColor,
                              tabular: true,
                            ),
                          ),
                        ),
                        if (showStatusBadge) ...[
                          const SizedBox(height: GVSpacing.xxs),
                          AnimatedSwitcher(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : GVMotion.fast,
                            child: GVPillBadge(
                              key: ValueKey<String>(movement.status),
                              label: statusLabel,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (showDivider)
              Padding(
                padding: const EdgeInsets.only(left: 58),
                child: Divider(height: 1, thickness: 1, color: c.line),
              ),
          ],
        ),
      ),
    );

    if (movement.isSpecializedType) return rowContent;
    final canTogglePaid = !isInc || !mStatus.isPaid;
    final isPaid = mStatus.isPaid;
    final toggleColor = isPaid ? c.amber : c.green;
    return Dismissible(
      key: ValueKey<String>('mv-row-${movement.id}'),
      direction: canTogglePaid ? DismissDirection.horizontal : DismissDirection.endToStart,
      confirmDismiss: (direction) async {
        HapticFeedback.mediumImpact();
        if (direction == DismissDirection.startToEnd && canTogglePaid) {
          final nextStatus = isPaid ? MovementStatus.pending : MovementStatus.paid;
          final toggled = MovementModel.fromRow(movement.toRow())..status = nextStatus.wireValue;
          await state.saveMovement(toggled);
          return false;
        }
        return true;
      },
      onDismissed: (_) async {
        final deleted = MovementModel.fromRow(movement.toRow());
        final messenger = ScaffoldMessenger.maybeOf(context);
        final owner = state.session?.user.id;
        final deletion = state.deleteMovement(deleted.id);
        showGVToastWithMessenger(
          messenger,
          c,
          'Eliminado: ${deleted.desc.isNotEmpty ? deleted.desc : sub}',
          tone: GVToastTone.info,
          actionLabel: 'Deshacer',
          onAction: () {
            if (owner == state.session?.user.id) state.saveMovement(deleted);
          },
        );
        await deletion;
      },
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: GVSpacing.xxs),
        padding: const EdgeInsets.symmetric(horizontal: GVSpacing.md),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: toggleColor.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(GVRadius.md),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isPaid ? Icons.schedule_rounded : Icons.check_circle_rounded,
              color: toggleColor,
              size: 18,
            ),
            const SizedBox(width: GVSpacing.xs),
            Text(
              isPaid ? MovementStatus.pending.labelEs : MovementStatus.paid.labelEs,
              style: GVTxt.xs(c, color: toggleColor, weight: FontWeight.w700),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        margin: const EdgeInsets.symmetric(vertical: GVSpacing.xxs),
        padding: const EdgeInsets.symmetric(horizontal: GVSpacing.md),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: c.negativeBg,
          borderRadius: BorderRadius.circular(GVRadius.md),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Eliminar',
              style: GVTxt.xs(c, color: c.red, weight: FontWeight.w700),
            ),
            const SizedBox(width: GVSpacing.xs),
            Icon(Icons.delete_outline_rounded, color: c.red, size: 18),
          ],
        ),
      ),
      child: rowContent,
    );
  }
}

/// Floating Apple HIG glass bottom dock capsule with subtle double specular border
/// and tactile spring quick-add action.
class GVGlassDock extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  const GVGlassDock({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return RepaintBoundary(
      child: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            GVSpacing.sm,
            0,
            GVSpacing.sm,
            bottomInset > 0 ? bottomInset + 4 : GVSpacing.sm,
          ),
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(GVRadius.sheet),
                  boxShadow: c.dockShadow,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(GVRadius.sheet),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: Container(
                      decoration: BoxDecoration(
                        color: c.navGlass,
                        borderRadius: BorderRadius.circular(GVRadius.sheet),
                        border: Border.all(color: c.glassBorder, width: 1),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(GVRadius.sheet - 1),
                          border: Border(
                            top: BorderSide(color: c.glassInnerHighlight, width: 0.75),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: GVSpacing.xs,
                            vertical: GVSpacing.xs,
                          ),
                          child: Row(
                            children: [
                              _tabItem(
                                context,
                                c,
                                0,
                                Icons.home_outlined,
                                Icons.home_rounded,
                                'Inicio',
                              ),
                              _tabItem(
                                context,
                                c,
                                1,
                                Icons.format_list_bulleted_rounded,
                                Icons.format_list_bulleted_rounded,
                                'Movs',
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: GVSpacing.xs),
                                child: Tooltip(
                                  message: 'Nuevo movimiento',
                                  child: Semantics(
                                    button: true,
                                    label: 'Nuevo movimiento',
                                    child: _DockAddButton(colors: c, onAdd: onAdd),
                                  ),
                                ),
                              ),
                              _tabItem(
                                context,
                                c,
                                2,
                                Icons.track_changes_rounded,
                                Icons.track_changes_rounded,
                                'Metas',
                              ),
                              _tabItem(
                                context,
                                c,
                                3,
                                Icons.settings_outlined,
                                Icons.settings_rounded,
                                'Ajustes',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabItem(
    BuildContext context,
    GVColors c,
    int index,
    IconData icon,
    IconData activeIcon,
    String label,
  ) {
    final active = selectedIndex == index;
    final color = active ? c.acc : c.mut;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        child: GVSpringTap(
          onTap: () => onSelect(index),
          pressedScale: 0.91,
          haptic: true,
          focusBorderRadius: GVRadius.md,
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 240),
            curve: GVMotion.standard,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(vertical: GVSpacing.xs, horizontal: GVSpacing.xxs),
            decoration: BoxDecoration(
              color: active ? c.accentBg : Colors.transparent,
              borderRadius: BorderRadius.circular(GVRadius.md),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: active ? 1.08 : 1.0,
                  duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: Icon(active ? activeIcon : icon, size: 22, color: color),
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: reduceMotion ? Duration.zero : GVMotion.fast,
                  style: GVTxt.xs2(
                    c,
                    color: color,
                    weight: active ? FontWeight.w700 : FontWeight.w500,
                    letterSpacing: 0,
                  ),
                  child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DockAddButton extends StatefulWidget {
  final GVColors colors;
  final VoidCallback onAdd;

  const _DockAddButton({required this.colors, required this.onAdd});

  @override
  State<_DockAddButton> createState() => _DockAddButtonState();
}

class _DockAddButtonState extends State<_DockAddButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: GVSpringTap(
        onTap: widget.onAdd,
        pressedScale: 0.88,
        haptic: true,
        focusBorderRadius: GVRadius.pill,
        child: Material(
          color: c.acc,
          shape: const CircleBorder(),
          elevation: 0,
          child: SizedBox(
            width: 42,
            height: 42,
            child: AnimatedRotation(
              turns: (!reduceMotion && _pressed) ? 0.125 : 0.0,
              duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
              curve: GVMotion.standard,
              child: Icon(Icons.add_rounded, color: c.ink, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}

/// Official Google "G" vector mark rendered via CustomPainter for Sign-In buttons.
class GoogleGIcon extends StatelessWidget {
  final double size;
  const GoogleGIcon({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Google',
      child: CustomPaint(size: Size.square(size), painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.19;
    final center = Offset(s / 2, s / 2);
    final radius = (s - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    canvas.drawArc(
      rect,
      -145 * math.pi / 180,
      103 * math.pi / 180,
      false,
      arcPaint(GVColors.googleRed),
    );
    canvas.drawArc(
      rect,
      145 * math.pi / 180,
      72 * math.pi / 180,
      false,
      arcPaint(GVColors.googleYellow),
    );
    canvas.drawArc(
      rect,
      40 * math.pi / 180,
      107 * math.pi / 180,
      false,
      arcPaint(GVColors.googleGreen),
    );
    canvas.drawArc(
      rect,
      -5 * math.pi / 180,
      48 * math.pi / 180,
      false,
      arcPaint(GVColors.googleBlue),
    );

    final barPaint = Paint()
      ..color = GVColors.googleBlue
      ..style = PaintingStyle.fill;
    final barTop = center.dy - stroke * 0.48;
    canvas.drawRect(
      Rect.fromLTRB(center.dx, barTop, s - stroke * 0.04, barTop + stroke * 0.96),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
