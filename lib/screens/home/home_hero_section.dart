import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/gv_components.dart';
import '../ledger_sheets.dart';

/// Open, calm balance hero with rolling currency figures, inline metric drill-downs,
/// quick action pills, and unified quick-entry/frequents sheets.
class HomeHeroSection extends StatelessWidget {
  final GoldVaultState state;
  final TextEditingController quickController;
  final VoidCallback onSubmitQuickEntry;
  final void Function({MovementModel? editing, MovementModel? prefilled}) onOpenSheet;
  final ValueChanged<MovementFilter>? onOpenFilteredMovements;

  const HomeHeroSection({
    super.key,
    required this.state,
    required this.quickController,
    required this.onSubmitQuickEntry,
    required this.onOpenSheet,
    this.onOpenFilteredMovements,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final st = state;
    final heroLoanPill = st.showRealAvailableHero
        ? st.uncoveredLoanPaymentsTotal
        : st.scheduledLoanPaymentsTotal;
    final pendingPill = st.showRealAvailableHero
        ? st.cyclePendingExpenseOnlyTotal
        : st.pendingExpenseTotal;
    final heroLabel = st.showRealAvailableHero
        ? (st.usesCustomCycle
              ? 'Disponible real (${cycleRangeLabel(st.cycleFrom, st.cycleTo)})'
              : 'Disponible real')
        : (st.usesCustomCycle
              ? 'Libre al cierre (${cycleRangeLabel(st.cycleFrom, st.cycleTo)})'
              : (st.isCurrentCycle ? 'Libre este mes' : 'Libre en ${monthShortLabel(st.ym)}'));

    return GVFadeSlideIn(
      index: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tooltip(
            message: 'Ver cálculo',
            child: Semantics(
              button: true,
              label: '$heroLabel: ${formatMoney(st.heroPrimaryAmount)}. Toca para ver cálculo.',
              child: InkWell(
                borderRadius: BorderRadius.circular(GVRadius.xs),
                onTap: () => showCycleBreakdownSheet(context, st),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: GVSpacing.xs),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          heroLabel,
                          style: GVTxt.sm(c, weight: FontWeight.w500, color: c.mut),
                        ),
                      ),
                      const SizedBox(width: GVSpacing.xs),
                      Icon(Icons.info_outline_rounded, size: 16, color: c.mut),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: GVSpacing.xxs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: GVAnimatedMoney(
              amount: st.heroPrimaryAmount,
              style: GVTxt.display(
                c,
                color: st.heroPrimaryAmount < 0 ? c.red : c.txt,
              ).copyWith(fontSize: 42, letterSpacing: -1.6),
            ),
          ),
          if (heroLoanPill > 0 ||
              pendingPill > 0 ||
              (st.showRealAvailableHero && st.creditCardsDebtCop > 0)) ...[
            const SizedBox(height: GVSpacing.xs + 2),
            Wrap(
              spacing: GVSpacing.xs + 2,
              runSpacing: GVSpacing.xs,
              children: [
                if (heroLoanPill > 0)
                  GVPillBadge(
                    label: st.showRealAvailableHero && st.savingsEarmarkedForLoansCop > 0
                        ? 'Cuota sin cajita ${formatMoney(heroLoanPill)}'
                        : 'Cuota crédito ${formatMoney(heroLoanPill)}',
                    color: c.amber,
                  ),
                if (pendingPill > 0)
                  GVPillBadge(label: 'Pendientes ${formatMoney(pendingPill)}', color: c.blue),
                if (st.showRealAvailableHero && st.creditCardsDebtCop > 0)
                  GVPillBadge(
                    label: 'Tarjetas ${formatMoney(st.creditCardsDebtCop)}',
                    color: c.red,
                  ),
              ],
            ),
          ],
          const SizedBox(height: GVSpacing.lg - 2),
          IntrinsicHeight(
            child: Row(
              children: [
                _inlineMetric(
                  c,
                  'Ingresos',
                  st.monthIncome,
                  Icons.south_west_rounded,
                  c.green,
                  onTap: onOpenFilteredMovements != null
                      ? () => onOpenFilteredMovements!(MovementFilter.income)
                      : null,
                ),
                VerticalDivider(
                  width: GVSpacing.md,
                  thickness: 1,
                  indent: 6,
                  endIndent: 6,
                  color: c.line,
                ),
                _inlineMetric(
                  c,
                  'Gastos',
                  st.monthExpense,
                  Icons.north_east_rounded,
                  c.red,
                  onTap: onOpenFilteredMovements != null
                      ? () => onOpenFilteredMovements!(MovementFilter.expense)
                      : null,
                ),
                VerticalDivider(
                  width: GVSpacing.md,
                  thickness: 1,
                  indent: 6,
                  endIndent: 6,
                  color: c.line,
                ),
                _inlineMetric(
                  c,
                  'Ahorro',
                  st.monthSaving,
                  Icons.savings_outlined,
                  c.blue,
                  onTap: onOpenFilteredMovements != null
                      ? () => onOpenFilteredMovements!(MovementFilter.saving)
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: GVSpacing.lg),
          Wrap(
            spacing: GVSpacing.xs + 2,
            runSpacing: GVSpacing.xs + 2,
            children: [
              if (MediaQuery.sizeOf(context).width < 920)
                _actionPill(
                  c,
                  icon: Icons.add_rounded,
                  label: 'Registrar',
                  primary: true,
                  onTap: () => onOpenSheet(),
                ),
              _actionPill(
                c,
                icon: Icons.bolt_rounded,
                label: 'Rápido',
                onTap: () => _showQuickEntrySheet(context, c),
              ),
              if (st.curSpace.frequents.isNotEmpty)
                _actionPill(
                  c,
                  icon: Icons.repeat_rounded,
                  label: 'Frecuentes',
                  onTap: () => _showFrequentsSheet(context, c, st),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _inlineMetric(
    GVColors c,
    String label,
    int amount,
    IconData icon,
    Color iconColor, {
    VoidCallback? onTap,
  }) {
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: GVSpacing.xxs, vertical: GVSpacing.xs),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 13, color: iconColor),
                const SizedBox(width: GVSpacing.xxs),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GVTxt.xs(c, color: c.mut),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: GVAnimatedMoney(
                amount: amount,
                style: GVTxt.body(c, weight: FontWeight.w600, tabular: true),
              ),
            ),
          ],
        ),
      ),
    );

    if (onTap == null) return Expanded(child: content);

    return Expanded(
      child: Semantics(
        button: true,
        label: 'Ver $label: ${formatMoney(amount)}',
        child: GVSpringTap(
          onTap: onTap,
          pressedScale: 0.96,
          haptic: true,
          focusBorderRadius: GVRadius.control,
          child: ColoredBox(color: Colors.transparent, child: content),
        ),
      ),
    );
  }

  Widget _actionPill(
    GVColors c, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool primary = false,
  }) {
    final bg = primary ? c.acc : c.card;
    final fg = primary ? c.ink : c.txt;
    return Semantics(
      button: true,
      label: label,
      child: GVSpringTap(
        onTap: onTap,
        pressedScale: 0.95,
        haptic: true,
        focusBorderRadius: GVRadius.pill,
        child: Material(
          color: bg,
          shape: StadiumBorder(side: primary ? BorderSide.none : BorderSide(color: c.line)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: GVSpacing.s14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: GVSpacing.xs),
                Text(
                  label,
                  style: GVTxt.xs(c, weight: FontWeight.w600, color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showQuickEntrySheet(BuildContext context, GVColors c) {
    showGVSheet<void>(
      context: context,
      builder: (sheetCtx) => GVSheetContainer(
        title: 'Registro rápido',
        subtitle: 'Escribe el gasto como hablas y lo prellenamos por ti.',
        child: Row(
          children: [
            Expanded(
              child: GVTextField(
                controller: quickController,
                hintText: 'Ej: 20 mil almuerzo en nequi',
                prefixIcon: Icons.bolt_rounded,
                autofocus: true,
                onSubmitted: (_) {
                  Navigator.pop(sheetCtx);
                  onSubmitQuickEntry();
                },
              ),
            ),
            const SizedBox(width: GVSpacing.xs + 2),
            Semantics(
              button: true,
              label: 'Continuar registro rápido',
              child: Material(
                color: c.acc,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    onSubmitQuickEntry();
                  },
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(Icons.arrow_upward_rounded, color: c.ink, size: 20),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFrequentsSheet(BuildContext context, GVColors c, GoldVaultState st) {
    final items = st.curSpace.frequents.take(8).toList();
    showGVSheet<void>(
      context: context,
      builder: (sheetCtx) => GVSheetContainer(
        title: 'Pagos frecuentes',
        subtitle: 'Toca uno para registrarlo al instante en este mes.',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: items.asMap().entries.map((entry) {
            final idx = entry.key;
            final f = entry.value;
            final showDiv = idx < items.length - 1;
            return Column(
              children: [
                InkWell(
                  onTap: () async {
                    Navigator.pop(sheetCtx);
                    final mv = MovementModel(
                      id: genId('mv'),
                      space: st.curSpace.id,
                      date: todayIso(),
                      type: MovementType.expense.wireValue,
                      desc: f.desc,
                      amount: f.amount,
                      category: f.category,
                      account: f.account,
                      status: MovementStatus.paid.wireValue,
                    );
                    await st.saveMovement(mv);
                    if (context.mounted) {
                      showGVToast(
                        context,
                        'Registrado: ${f.desc} ${formatMoney(f.amount)}',
                        tone: GVToastTone.success,
                      );
                    }
                  },
                  borderRadius: BorderRadius.circular(GVRadius.control),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11, horizontal: GVSpacing.xxs),
                    child: Row(
                      children: [
                        GVSquircleIcon(
                          size: 36,
                          child: Icon(categoryIconData(f.category), size: 17, color: c.txt),
                        ),
                        const SizedBox(width: GVSpacing.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(f.desc, style: GVTxt.body(c, weight: FontWeight.w600)),
                              Text('${f.category} · ${f.account}', style: GVTxt.xs(c)),
                            ],
                          ),
                        ),
                        Text(
                          formatMoney(f.amount),
                          style: GVTxt.body(c, weight: FontWeight.w600, tabular: true),
                        ),
                      ],
                    ),
                  ),
                ),
                if (showDiv)
                  Padding(
                    padding: const EdgeInsets.only(left: 50),
                    child: Divider(height: 1, color: c.line),
                  ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}
