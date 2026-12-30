import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/gv_components.dart';

/// Grouped pending income, pending expenses, scheduled loan installments, and recent activity.
class HomeActivitySection extends StatelessWidget {
  final GoldVaultState state;
  final List<MovementModel> pendingIncome;
  final List<MovementModel> pendingExpenses;
  final List<MovementModel> recent;
  final void Function({MovementModel? editing, MovementModel? prefilled}) onOpenSheet;
  final VoidCallback? onSeeAllMovements;
  final VoidCallback onJumpToDebt;

  const HomeActivitySection({
    super.key,
    required this.state,
    required this.pendingIncome,
    required this.pendingExpenses,
    required this.recent,
    required this.onOpenSheet,
    this.onSeeAllMovements,
    required this.onJumpToDebt,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final st = state;
    final shownPend = pendingExpenses.take(6).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pendingIncome.isNotEmpty) ...[
          _sectionLabel(
            c,
            'Ingresos por recibir',
            trailing: GVPillBadge(label: formatMoney(st.pendingIncomeTotal), color: c.green),
          ),
          const SizedBox(height: GVSpacing.xs + 2),
          GVCard(
            padding: const EdgeInsets.symmetric(horizontal: GVSpacing.s14, vertical: GVSpacing.xs),
            child: Column(
              children: pendingIncome.asMap().entries.map((entry) {
                return GVMovementRow(
                  state: st,
                  movement: entry.value,
                  onTap: () => onOpenSheet(editing: entry.value),
                  showDivider: entry.key < pendingIncome.length - 1,
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: GVSpacing.lg + 2),
        ],
        if (pendingExpenses.isNotEmpty || st.scheduledLoanPayments.isNotEmpty) ...[
          _sectionLabel(
            c,
            'Pendiente por pagar',
            trailing: GVPillBadge(
              label: formatMoney(
                (st.showRealAvailableHero
                        ? st.cyclePendingExpenseOnlyTotal
                        : st.pendingExpenseTotal) +
                    st.scheduledLoanPaymentsTotal,
              ),
              color: c.amber,
            ),
          ),
          const SizedBox(height: GVSpacing.xs + 2),
          GVCard(
            padding: const EdgeInsets.symmetric(horizontal: GVSpacing.s14, vertical: GVSpacing.xs),
            child: Column(
              children: [
                ...st.scheduledLoanPayments.asMap().entries.map((entry) {
                  final item = entry.value;
                  final showDiv =
                      entry.key < st.scheduledLoanPayments.length - 1 || shownPend.isNotEmpty;
                  return _buildScheduledLoanRow(c, item.loan, item.dueDate, item.amount, showDiv);
                }),
                ...shownPend.asMap().entries.map((entry) {
                  return GVMovementRow(
                    state: st,
                    movement: entry.value,
                    onTap: () => onOpenSheet(editing: entry.value),
                    showDivider: entry.key < shownPend.length - 1,
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: GVSpacing.lg + 2),
        ],
        if (recent.isNotEmpty) ...[
          _sectionLabel(
            c,
            'Actividad reciente',
            trailing: onSeeAllMovements != null
                ? Semantics(
                    button: true,
                    label: 'Ver todos los movimientos',
                    child: InkWell(
                      onTap: onSeeAllMovements,
                      borderRadius: BorderRadius.circular(GVRadius.pill),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: GVSpacing.sm,
                          vertical: GVSpacing.xs,
                        ),
                        child: Text(
                          'Ver todos',
                          style: GVTxt.xs(c, weight: FontWeight.w600, color: c.blue),
                        ),
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(height: GVSpacing.xs + 2),
          GVCard(
            padding: const EdgeInsets.symmetric(horizontal: GVSpacing.s14, vertical: GVSpacing.xs),
            child: Column(
              children: recent.asMap().entries.map((entry) {
                return GVMovementRow(
                  state: st,
                  movement: entry.value,
                  onTap: () => onOpenSheet(editing: entry.value),
                  showDivider: entry.key < recent.length - 1,
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: GVSpacing.lg + 2),
        ],
      ],
    );
  }

  Widget _sectionLabel(GVColors c, String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: GVSpacing.xxs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              title,
              style: GVTxt.sm(c, weight: FontWeight.w600, color: c.mut),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  Widget _buildScheduledLoanRow(
    GVColors c,
    LoanItem loan,
    String dueDate,
    int amount,
    bool showDivider,
  ) {
    return Column(
      children: [
        Semantics(
          button: true,
          label: '${loan.name}, cuota de ${formatMoney(amount)}, vence ${shortDateEs(dueDate)}',
          child: InkWell(
            onTap: onJumpToDebt,
            borderRadius: BorderRadius.circular(GVRadius.md),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: GVSpacing.s12,
                horizontal: GVSpacing.xxs,
              ),
              child: Row(
                children: [
                  GVSquircleIcon(
                    size: 40,
                    backgroundColor: c.warningBg,
                    borderColor: c.warningBorder,
                    child: Icon(Icons.account_balance_rounded, size: 18, color: c.amber),
                  ),
                  const SizedBox(width: GVSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loan.name,
                          style: GVTxt.body(c, weight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Vence ${shortDateEs(dueDate)}${loan.account != null ? ' · ${loan.account}' : ''}',
                          style: GVTxt.xs(c),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: GVSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '−${formatMoney(amount)}',
                        style: GVTxt.body(c, weight: FontWeight.w600, color: c.txt, tabular: true),
                      ),
                      const SizedBox(height: GVSpacing.xxs),
                      GVPillBadge(label: 'Cuota crédito', color: c.amber),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Padding(
            padding: const EdgeInsets.only(left: 58),
            child: Divider(height: 1, thickness: 1, color: c.line),
          ),
      ],
    );
  }
}
