import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/charts.dart';
import '../../widgets/gv_components.dart';
import '../ledger_sheets.dart';

/// Monthly overview card containing Categories (donut + budgets), Trend (6 cycles), and Accounts/Debts.
class HomeOverviewSection extends StatelessWidget {
  final GoldVaultState state;
  final SummaryTab summaryTab;
  final ValueChanged<SummaryTab> onTabChanged;
  final GlobalKey summaryKey;
  final GlobalKey debtKey;
  final Map<String, int> byCat;
  final List<MapEntry<String, int>> catEntries;
  final int maxCat;
  final Map<String, int> byAcct;

  const HomeOverviewSection({
    super.key,
    required this.state,
    required this.summaryTab,
    required this.onTabChanged,
    required this.summaryKey,
    required this.debtKey,
    required this.byCat,
    required this.catEntries,
    required this.maxCat,
    required this.byAcct,
  });

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final st = state;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return GVFadeSlideIn(
      index: 2,
      child: Column(
        key: summaryKey,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: GVSpacing.xxs),
            child: Text(
              'Resumen',
              style: GVTxt.sm(c, weight: FontWeight.w600, color: c.mut),
            ),
          ),
          const SizedBox(height: GVSpacing.xs + 2),
          GVCard(
            padding: const EdgeInsets.all(GVSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GVSegmentedControl<SummaryTab>(
                  value: summaryTab,
                  items: [for (final tab in SummaryTab.values) (tab, tab.labelEs)],
                  onChanged: onTabChanged,
                ),
                const SizedBox(height: GVSpacing.md),
                AnimatedSize(
                  duration: reduceMotion ? Duration.zero : GVMotion.medium,
                  curve: GVMotion.standard,
                  alignment: Alignment.topCenter,
                  child: AnimatedSwitcher(
                    duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 240),
                    switchInCurve: GVMotion.standard,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.03),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey<String>('${summaryTab.wireValue}-${st.ym}'),
                      child: switch (summaryTab) {
                        SummaryTab.categories => _buildCategoriesView(c, st),
                        SummaryTab.trend => TrendChartWidget(
                          spaceMovements: st.spaceMovements,
                          currentYm: st.ym,
                          cycleStartDay: st.curSpace.cycleStartDay,
                        ),
                        SummaryTab.accounts => _buildAccountsView(context, c, st),
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesView(GVColors c, GoldVaultState st) {
    if (catEntries.isEmpty) {
      return const GVEmptyState(
        icon: Icons.pie_chart_outline_rounded,
        title: 'Sin gastos registrados este mes.',
        inCard: false,
      );
    }
    return Column(
      children: [
        DonutChartWidget(byCat: byCat, totalExpense: st.monthExpense),
        ...catEntries.take(6).map((e) {
          final cap = st.curSpace.budgets[e.key];
          final catCol = categoryColor(e.key, c);
          final ratio = cap != null && cap > 0
              ? (e.value / cap).clamp(0.0, 1.0)
              : (e.value / maxCat).clamp(0.06, 1.0);
          final barCol = cap != null && cap > 0
              ? (e.value >= cap ? c.red : (e.value >= cap * 0.8 ? c.amber : catCol))
              : catCol;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                GVSquircleIcon(
                  size: 36,
                  radius: GVRadius.control - 2,
                  backgroundColor: catCol.withValues(alpha: c.isDark ? 0.14 : 0.10),
                  borderColor: catCol.withValues(alpha: c.isDark ? 0.26 : 0.20),
                  child: Icon(categoryIconData(e.key), size: 17, color: catCol),
                ),
                const SizedBox(width: GVSpacing.s12),
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              e.key,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GVTxt.sm(c, weight: FontWeight.w600, color: c.txt),
                            ),
                          ),
                          const SizedBox(width: GVSpacing.xs + 2),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                cap != null
                                    ? '${formatMoney(e.value)} / ${formatMoney(cap)}'
                                    : formatMoney(e.value),
                                style: GVTxt.sm(
                                  c,
                                  weight: FontWeight.w600,
                                  color: c.txt,
                                  tabular: true,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: GVSpacing.xs),
                      GVAnimatedProgressBar(value: ratio, color: barCol, height: 5),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  AccountType _resolvedAccountType(AccountItem acct) {
    final parsed = acct.typeEnum;
    if (parsed != AccountType.bank) return parsed;
    return AccountType.inferFromName(acct.name);
  }

  String _accountTypeLabel(AccountItem acct) => _resolvedAccountType(acct).labelEs;

  String _formatAnnualRate(double? rate) {
    if (rate == null || rate <= 0) return '';
    return rate % 1 == 0
        ? '${rate.round()}% E.A.'
        : '${rate.toStringAsFixed(1).replaceAll('.', ',')}% E.A.';
  }

  IconData _accountTypeIcon(AccountItem acct) => switch (_resolvedAccountType(acct)) {
    AccountType.pocket => Icons.lock_outline_rounded,
    AccountType.savings => Icons.savings_rounded,
    AccountType.cash => Icons.payments_rounded,
    AccountType.wallet => Icons.account_balance_wallet_rounded,
    AccountType.bank => Icons.account_balance_rounded,
  };

  Color _accountTypeColor(AccountItem acct, GVColors c) => switch (_resolvedAccountType(acct)) {
    AccountType.pocket || AccountType.savings => c.green,
    AccountType.cash => c.amber,
    AccountType.wallet => c.blue,
    AccountType.bank => c.acc,
  };

  Widget _buildActiveAccountRow(
    BuildContext context,
    GVColors c,
    GoldVaultState st,
    AccountItem acct,
  ) {
    final typeLabel = _accountTypeLabel(acct);
    final rateLabel = _formatAnnualRate(acct.annualRate);
    final metaLabel = rateLabel.isNotEmpty ? '$typeLabel · $rateLabel' : typeLabel;
    final tint = _accountTypeColor(acct, c);
    final note = acct.notes?.trim() ?? '';
    return Semantics(
      button: true,
      label: '${acct.name}, ${formatCurrency(acct.balance, acct.currency)}',
      child: InkWell(
        onTap: () => showAccountEditorSheet(context, c, st, editing: acct),
        borderRadius: BorderRadius.circular(GVRadius.control),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: GVSpacing.s14, vertical: GVSpacing.s12),
          decoration: BoxDecoration(
            color: c.card2,
            borderRadius: BorderRadius.circular(GVRadius.control),
            border: Border.all(color: c.line),
          ),
          child: Row(
            children: [
              GVSquircleIcon(
                size: 34,
                backgroundColor: tint.withValues(alpha: 0.14),
                borderColor: tint.withValues(alpha: 0.24),
                child: Icon(_accountTypeIcon(acct), size: 17, color: tint),
              ),
              const SizedBox(width: GVSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      acct.name,
                      style: GVTxt.sm(
                        c,
                        weight: FontWeight.w600,
                        color: acct.excluded ? c.mut : c.txt,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: GVSpacing.xs,
                      runSpacing: GVSpacing.xxs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          metaLabel,
                          style: GVTxt.xs2(c, color: rateLabel.isNotEmpty ? c.green : c.mut),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (acct.excluded) GVPillBadge(label: 'Excluida', color: c.mut),
                      ],
                    ),
                    if (note.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        note,
                        style: GVTxt.xs2(c, color: c.tertiary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: GVSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatCurrency(acct.balance, acct.currency),
                    style: GVTxt.body(
                      c,
                      weight: FontWeight.w700,
                      color: acct.excluded ? c.mut : c.txt,
                      tabular: true,
                    ),
                  ),
                  if (acct.currencyEnum == CurrencyCode.usd) ...[
                    const SizedBox(height: 2),
                    Text(
                      '≈ ${formatMoney(acct.balance * st.fxRate)} COP',
                      style: GVTxt.xs2(c, color: c.mut, tabular: true),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveAccountCard(
    BuildContext context,
    GVColors c,
    GoldVaultState st,
    AccountItem acct,
  ) {
    final rateLabel = _formatAnnualRate(acct.annualRate);
    final note = acct.notes?.trim() ?? '';
    return Semantics(
      button: true,
      label: '${acct.name}, ${formatCurrency(acct.balance, acct.currency)}',
      child: InkWell(
        onTap: () => showAccountEditorSheet(context, c, st, editing: acct),
        borderRadius: BorderRadius.circular(GVRadius.control),
        child: Container(
          padding: const EdgeInsets.all(GVSpacing.s14),
          decoration: BoxDecoration(
            color: c.card2,
            borderRadius: BorderRadius.circular(GVRadius.control),
            border: Border.all(color: c.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      acct.name,
                      style: GVTxt.xs(
                        c,
                        weight: FontWeight.w600,
                        color: acct.excluded ? c.mut : c.txt,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: GVSpacing.xs),
                  Text(_accountTypeLabel(acct), style: GVTxt.xs2(c, color: c.mut), maxLines: 1),
                ],
              ),
              if (acct.excluded) ...[
                const SizedBox(height: GVSpacing.xxs),
                GVPillBadge(label: 'Excluida', color: c.mut),
              ],
              if (rateLabel.isNotEmpty) ...[
                const SizedBox(height: GVSpacing.xxs),
                Text(
                  rateLabel,
                  style: GVTxt.xs2(c, color: c.green, weight: FontWeight.w600),
                ),
              ],
              if (note.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  note,
                  style: GVTxt.xs2(c, color: c.tertiary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: GVSpacing.xs + 2),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      formatCurrency(acct.balance, acct.currency),
                      style: GVTxt.body(
                        c,
                        weight: FontWeight.w700,
                        color: acct.excluded ? c.mut : c.txt,
                        tabular: true,
                      ),
                    ),
                  ),
                  if (acct.currencyEnum == CurrencyCode.usd) ...[
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '≈ ${formatMoney(acct.balance * st.fxRate)} COP',
                        style: GVTxt.xs2(c, color: c.mut, tabular: true),
                        maxLines: 1,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccountsView(BuildContext context, GVColors c, GoldVaultState st) {
    final hasLedger =
        st.spaceAccounts.isNotEmpty || st.spaceCreditCards.isNotEmpty || st.spaceLoans.isNotEmpty;

    if (!hasLedger) {
      return LayoutBuilder(
        builder: (context, constraints) {
          const spacing = GVSpacing.sm;
          final tileWidth = constraints.maxWidth >= 240
              ? (constraints.maxWidth - spacing) / 2
              : constraints.maxWidth;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: st.curSpace.accounts.map((acc) {
              return Container(
                width: tileWidth,
                padding: const EdgeInsets.all(GVSpacing.s14),
                decoration: BoxDecoration(
                  color: c.card2,
                  borderRadius: BorderRadius.circular(GVRadius.control),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      acc,
                      style: GVTxt.xs(c, weight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: GVSpacing.xxs),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatMoney(byAcct[acc] ?? 0),
                        style: GVTxt.body(c, weight: FontWeight.w700, tabular: true),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          );
        },
      );
    }

    double copBalance(AccountItem a) =>
        a.currencyEnum == CurrencyCode.usd ? a.balance * st.fxRate : a.balance;
    final sortedAccounts = List<AccountItem>.from(st.spaceAccounts)
      ..sort((a, b) {
        final cmp = copBalance(b).compareTo(copBalance(a));
        return cmp != 0 ? cmp : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    final nonZeroAccounts = sortedAccounts.where((a) => a.balance.abs() > 0.005).toList();
    final activeAccounts = nonZeroAccounts.isNotEmpty ? nonZeroAccounts : sortedAccounts;
    final zeroAccounts = nonZeroAccounts.isNotEmpty
        ? sortedAccounts.where((a) => a.balance.abs() <= 0.005).toList()
        : const <AccountItem>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (st.spaceAccounts.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'CUENTAS Y AHORRO',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GVTxt.xs2(
                    c,
                    color: c.tertiary,
                    weight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              const SizedBox(width: GVSpacing.xs + 2),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatMoney(st.totalLiquidBalanceCop),
                    style: GVTxt.xs2(c, color: c.mut, weight: FontWeight.w600, tabular: true),
                  ),
                ),
              ),
              const SizedBox(width: GVSpacing.xs),
              Semantics(
                button: true,
                label: 'Crear cuenta o bolsillo',
                child: InkWell(
                  onTap: () => showAccountEditorSheet(context, c, st),
                  borderRadius: BorderRadius.circular(GVRadius.pill),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: GVSpacing.sm,
                      vertical: GVSpacing.xs,
                    ),
                    child: Text(
                      '+ Crear',
                      style: GVTxt.xs2(c, color: c.blue, weight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: GVSpacing.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 460) {
                return Column(
                  children: [
                    for (var i = 0; i < activeAccounts.length; i++) ...[
                      if (i > 0) const SizedBox(height: GVSpacing.xs + 2),
                      _buildActiveAccountRow(context, c, st, activeAccounts[i]),
                    ],
                  ],
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < activeAccounts.length; i += 2) ...[
                    if (i > 0) const SizedBox(height: GVSpacing.sm),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _buildActiveAccountCard(context, c, st, activeAccounts[i]),
                          ),
                          if (i + 1 < activeAccounts.length) ...[
                            const SizedBox(width: GVSpacing.sm),
                            Expanded(
                              child: _buildActiveAccountCard(context, c, st, activeAccounts[i + 1]),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          if (zeroAccounts.isNotEmpty) ...[
            const SizedBox(height: GVSpacing.sm),
            Wrap(
              spacing: GVSpacing.xs + 2,
              runSpacing: GVSpacing.xs + 2,
              children: zeroAccounts.map((acct) {
                return InkWell(
                  onTap: () => showAccountEditorSheet(context, c, st, editing: acct),
                  borderRadius: BorderRadius.circular(GVRadius.control),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: GVSpacing.sm, vertical: 7),
                    decoration: BoxDecoration(
                      color: c.card2.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(GVRadius.control),
                      border: Border.all(color: c.line),
                    ),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: acct.name,
                            style: GVTxt.xs2(c, weight: FontWeight.w600, color: c.mut),
                          ),
                          TextSpan(
                            text: acct.excluded
                                ? ' · ${formatCurrency(0, acct.currency)} · Excluida'
                                : ' · ${formatCurrency(0, acct.currency)}',
                            style: GVTxt.xs2(c, color: c.tertiary, tabular: true),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
        if (st.spaceCreditCards.isNotEmpty) ...[
          const SizedBox(height: GVSpacing.lg - 2),
          Row(
            key: debtKey,
            children: [
              Expanded(
                child: Text(
                  'TARJETAS DE CRÉDITO',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GVTxt.xs2(
                    c,
                    color: c.tertiary,
                    weight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              const SizedBox(width: GVSpacing.xs + 2),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatMoney(st.totalCardsDebtCop),
                    style: GVTxt.xs2(c, color: c.mut, weight: FontWeight.w600, tabular: true),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: GVSpacing.sm),
          ...st.spaceCreditCards.map((card) => _buildCreditCardTile(context, c, st, card)),
        ],
        if (st.spaceLoans.isNotEmpty) ...[
          const SizedBox(height: GVSpacing.lg - 2),
          Row(
            key: st.spaceCreditCards.isEmpty ? debtKey : null,
            children: [
              Expanded(
                child: Text(
                  'PRÉSTAMOS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GVTxt.xs2(
                    c,
                    color: c.tertiary,
                    weight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              const SizedBox(width: GVSpacing.xs + 2),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatMoney(st.totalLoansDebtCop),
                    style: GVTxt.xs2(c, color: c.mut, weight: FontWeight.w600, tabular: true),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: GVSpacing.sm),
          ...st.spaceLoans.map((loan) => _buildLoanTile(context, c, st, loan)),
        ],
      ],
    );
  }

  Widget _buildCreditCardTile(
    BuildContext context,
    GVColors c,
    GoldVaultState st,
    CreditCardItem card,
  ) {
    final usedRatio = card.limit > 0 ? (card.currentBalance / card.limit).clamp(0.0, 1.0) : 0.0;
    final rateText = card.annualRate != null && card.annualRate! > 0
        ? (card.annualRate! % 1 == 0
              ? card.annualRate!.round().toString()
              : card.annualRate!.toStringAsFixed(1))
        : null;
    final metaParts = <String>[
      if (card.limit > 0) 'Cupo ${formatCurrency(card.limit, card.currency)}',
      if (card.cutDay != null) 'Corte día ${card.cutDay}',
      if (card.dueDay != null) 'Pago día ${card.dueDay}',
      if (card.minimumPayment > 0) 'Mín. ${formatCurrency(card.minimumPayment, card.currency)}',
      if (rateText != null) 'Tasa $rateText% E.A.',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: GVSpacing.sm),
      child: Semantics(
        button: true,
        label: '${card.name}, deuda ${formatCurrency(card.currentBalance, card.currency)}',
        child: InkWell(
          onTap: () => showEditCardSheet(context, c, st, card),
          borderRadius: BorderRadius.circular(GVRadius.control),
          child: Container(
            padding: const EdgeInsets.all(GVSpacing.s14),
            decoration: BoxDecoration(
              color: c.card2,
              borderRadius: BorderRadius.circular(GVRadius.control),
              border: Border.all(color: c.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(Icons.credit_card_rounded, size: 15, color: c.mut),
                          const SizedBox(width: GVSpacing.xs + 2),
                          Flexible(
                            child: Text(
                              card.name,
                              style: GVTxt.sm(c, weight: FontWeight.w600, color: c.txt),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: GVSpacing.xs + 2),
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                formatCurrency(card.currentBalance, card.currency),
                                style: GVTxt.body(
                                  c,
                                  weight: FontWeight.w700,
                                  color: card.currentBalance > 0 ? c.red : c.green,
                                  tabular: true,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: GVSpacing.xs),
                          Icon(Icons.tune_rounded, size: 15, color: c.mut),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: GVSpacing.xs),
                Padding(
                  padding: const EdgeInsets.only(left: 23),
                  child: Text(
                    metaParts.isNotEmpty
                        ? metaParts.join(' · ')
                        : 'Configurar cupo, corte y pago mínimo',
                    style: GVTxt.xs2(c, color: metaParts.isNotEmpty ? c.mut : c.blue),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (card.limit > 0) ...[
                  const SizedBox(height: GVSpacing.xs + 2),
                  GVAnimatedProgressBar(
                    value: usedRatio,
                    color: usedRatio >= 0.8 ? c.red : c.amber,
                    height: 4,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoanTile(BuildContext context, GVColors c, GoldVaultState st, LoanItem loan) {
    final paidRatio = loan.principal > 0
        ? ((loan.principal - loan.balance) / loan.principal).clamp(0.0, 1.0)
        : 0.0;
    final loanRateText = loan.annualRate != null && loan.annualRate! > 0
        ? (loan.annualRate! % 1 == 0
              ? loan.annualRate!.round().toString()
              : loan.annualRate!.toStringAsFixed(1))
        : null;
    final details = <String>[
      if (loan.cuota != null && loan.cuota! > 0)
        'Cuota ${formatCurrency(loan.cuota!, loan.currency)}',
      if (loan.termMonths != null) '${loan.paidCount}/${loan.termMonths} cuotas',
      if (loanRateText != null) 'Tasa $loanRateText% E.A.',
      if (loan.nextDueDate != null)
        'Próx. ${shortDateEs(loan.nextDueDate!)}'
      else if (loan.paymentDay != null)
        'Pago día ${loan.paymentDay}',
      if (loan.account != null && loan.account!.trim().isNotEmpty) loan.account!.trim(),
      if (loan.principal > 0 && (loan.principal - loan.balance).abs() > 1)
        'Capital ${formatCurrency(loan.principal, loan.currency)}',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: GVSpacing.sm),
      child: Semantics(
        button: true,
        label: '${loan.name}, saldo ${formatCurrency(loan.balance, loan.currency)}',
        child: InkWell(
          onTap: () => showEditLoanSheet(context, c, st, loan),
          borderRadius: BorderRadius.circular(GVRadius.control),
          child: Container(
            padding: const EdgeInsets.all(GVSpacing.s14),
            decoration: BoxDecoration(
              color: c.card2,
              borderRadius: BorderRadius.circular(GVRadius.control),
              border: Border.all(color: c.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        loan.name,
                        style: GVTxt.sm(c, weight: FontWeight.w600, color: c.txt),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: GVSpacing.xs + 2),
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                formatCurrency(loan.balance, loan.currency),
                                style: GVTxt.body(
                                  c,
                                  weight: FontWeight.w700,
                                  color: loan.balance > 0 ? c.red : c.green,
                                  tabular: true,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: GVSpacing.xs),
                          Icon(Icons.tune_rounded, size: 15, color: c.mut),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: GVSpacing.xs),
                Text(
                  details.isNotEmpty ? details.join(' · ') : 'Configurar cuota, plazo y tasa',
                  style: GVTxt.xs2(c, color: details.isNotEmpty ? c.mut : c.blue),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: GVSpacing.xs + 2),
                GVAnimatedProgressBar(value: paidRatio, color: c.blue, height: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
