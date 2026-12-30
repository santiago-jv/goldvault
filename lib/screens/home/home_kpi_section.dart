import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/gv_components.dart';

/// Compact side-by-side Bento KPI snapshot for Liquid Balance and Total Debt.
class HomeKpiSection extends StatelessWidget {
  final GoldVaultState state;
  final VoidCallback onTapLiquid;
  final VoidCallback onTapDebt;

  const HomeKpiSection({
    super.key,
    required this.state,
    required this.onTapLiquid,
    required this.onTapDebt,
  });

  String _shortCop(int val) {
    final abs = val.abs();
    if (abs >= 1000000) {
      final m = abs / 1000000.0;
      final rounded = (m * 10).round() / 10.0;
      final text = (rounded - rounded.roundToDouble()).abs() < 0.01
          ? rounded.round().toString()
          : rounded.toStringAsFixed(1).replaceAll('.', ',');
      return '${val < 0 ? '−' : ''}\$${text}M';
    }
    return formatCompact(val);
  }

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final st = state;
    final activeCount = st.spaceAccounts
        .where((a) => !a.excluded && a.balance.abs() > 0.005)
        .length;
    final savingsCop = st.savingsBalanceCop;
    final liquidSubtitle = savingsCop > 0 && activeCount > 0
        ? '$activeCount ${activeCount == 1 ? 'cuenta' : 'cuentas'} · Ahorro ${_shortCop(savingsCop)}'
        : activeCount > 0
        ? '$activeCount ${activeCount == 1 ? 'cuenta activa' : 'cuentas activas'}'
        : 'Sin saldo registrado';

    final debtAccent = st.totalDebtCop > 0 ? c.red : c.green;
    final debtSubtitle = st.totalCardsDebtCop > 0 && st.totalLoansDebtCop > 0
        ? 'TC ${_shortCop(st.totalCardsDebtCop)} · Prést. ${_shortCop(st.totalLoansDebtCop)}'
        : st.totalLoansDebtCop > 0
        ? 'Préstamos ${_shortCop(st.totalLoansDebtCop)}'
        : st.totalCardsDebtCop > 0
        ? 'Tarjetas ${_shortCop(st.totalCardsDebtCop)}'
        : 'Al día · Sin deudas';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _kpiCard(
              c,
              icon: Icons.account_balance_wallet_rounded,
              label: 'Saldo líquido',
              amount: st.totalLiquidBalanceCop,
              accent: c.green,
              valueColor: c.txt,
              subtitle: liquidSubtitle,
              onTap: onTapLiquid,
            ),
          ),
          const SizedBox(width: GVSpacing.sm),
          Expanded(
            child: _kpiCard(
              c,
              icon: Icons.credit_card_rounded,
              label: 'Deuda total',
              amount: st.totalDebtCop,
              accent: debtAccent,
              valueColor: debtAccent,
              subtitle: debtSubtitle,
              onTap: onTapDebt,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpiCard(
    GVColors c, {
    required IconData icon,
    required String label,
    required int amount,
    required Color accent,
    required Color valueColor,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: '$label: ${formatMoney(amount)}. $subtitle',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(GVRadius.card),
          focusColor: c.focusRing.withValues(alpha: 0.16),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(GVRadius.card),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.withValues(alpha: c.isDark ? 0.09 : 0.06),
                  c.card,
                ],
              ),
              border: Border.all(color: accent.withValues(alpha: c.isDark ? 0.20 : 0.16)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GVSquircleIcon(
                      size: 28,
                      backgroundColor: accent.withValues(alpha: 0.14),
                      borderColor: accent.withValues(alpha: 0.24),
                      child: Icon(icon, size: 15, color: accent),
                    ),
                    const SizedBox(width: GVSpacing.xs + 2),
                    Expanded(
                      child: Text(
                        label,
                        style: GVTxt.xs(c, weight: FontWeight.w600, color: c.mut),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 16, color: c.tertiary),
                  ],
                ),
                const SizedBox(height: GVSpacing.s12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: GVAnimatedMoney(
                    amount: amount,
                    style: GVTxt.h3(
                      c,
                      color: valueColor,
                    ).copyWith(fontSize: 21, letterSpacing: -0.6),
                  ),
                ),
                const SizedBox(height: GVSpacing.xs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    subtitle,
                    style: GVTxt.xs2(c, color: c.mut, weight: FontWeight.w500),
                    maxLines: 1,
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
