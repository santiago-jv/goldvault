import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/analytics_service.dart';
import '../../state/app_state.dart';
import '../../widgets/gv_components.dart';
import 'home/home_activity_section.dart';
import 'home/home_hero_section.dart';
import 'home/home_kpi_section.dart';
import 'home/home_overview_section.dart';
import 'space_modals.dart';

class HomeTab extends StatefulWidget {
  final GoldVaultState state;
  final TextEditingController quickController;
  final VoidCallback onSubmitQuickEntry;
  final void Function({MovementModel? editing, MovementModel? prefilled}) onOpenSheet;
  final VoidCallback? onNavigateMovements;

  const HomeTab({
    super.key,
    required this.state,
    required this.quickController,
    required this.onSubmitQuickEntry,
    required this.onOpenSheet,
    this.onNavigateMovements,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  SummaryTab _summaryTab = SummaryTab.categories;
  final _summaryKey = GlobalKey();
  final _debtKey = GlobalKey();

  void _openFilteredMovements(MovementFilter filter) {
    if (filter != MovementFilter.all) {
      AnalyticsService.instance.track(
        AnalyticsEvent.heroKpiDrilledDown,
        properties: {'metric': filter.wireValue},
      );
    }
    widget.state.setMovQuery('');
    widget.state.setMovFilter(filter.wireValue);
    widget.onNavigateMovements?.call();
  }

  void _jumpToAccounts({bool focusDebt = false}) {
    setState(() => _summaryTab = SummaryTab.accounts);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = (focusDebt ? _debtKey.currentContext : null) ?? _summaryKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
          alignment: 0.06,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final st = widget.state;
    final pend = st.showRealAvailableHero
        ? (st.activeMonthMovements
              .where((m) => m.statusEnum.isOpenPending && m.typeEnum == MovementType.expense)
              .toList()
            ..sort((a, b) => a.date.compareTo(b.date)))
        : st.pendingMovements;
    final pendingIncome = st.pendingIncomeMovements.take(4).toList();

    // Keep only the four newest paid rows without sorting the entire ledger on rebuild.
    final recent = <MovementModel>[];
    final byCat = <String, int>{};
    final byAcct = <String, int>{};
    for (final m in st.monthMovements) {
      if (!m.statusEnum.isPaid) continue;
      final position = recent.indexWhere((other) => other.date.compareTo(m.date) < 0);
      if (position >= 0 || recent.length < 4) {
        recent.insert(position < 0 ? recent.length : position, m);
        if (recent.length > 4) recent.removeLast();
      }
      if (m.typeEnum == MovementType.expense && _summaryTab == SummaryTab.categories) {
        final cat = m.category ?? 'Otros';
        byCat[cat] = (byCat[cat] ?? 0) + m.amount;
      }
      if (_summaryTab == SummaryTab.accounts &&
          (m.typeEnum == MovementType.expense || m.typeEnum == MovementType.saving) &&
          m.paymentMethodEnum == PaymentMethod.account) {
        final acc = m.account ?? '—';
        byAcct[acc] = (byAcct[acc] ?? 0) + m.amount;
      }
    }
    final catEntries = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final maxCat = catEntries.isNotEmpty && catEntries.first.value > 0 ? catEntries.first.value : 1;

    return RefreshIndicator(
      color: c.acc,
      onRefresh: () => st.syncAll(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: GVSpacing.homePadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Minimal Top Bar: Space selector + Month stepper
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Tooltip(
                    message: 'Cambiar espacio',
                    child: Semantics(
                      button: true,
                      label: 'Espacio actual: ${st.curSpace.name}. Toca para cambiar.',
                      child: InkWell(
                        onTap: () => showSpacesSheet(context, st),
                        borderRadius: BorderRadius.circular(GVRadius.pill),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: GVSpacing.s12,
                            vertical: GVSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: c.card,
                            borderRadius: BorderRadius.circular(GVRadius.pill),
                            border: Border.all(color: c.line),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.account_balance_wallet_outlined, size: 15, color: c.txt),
                              const SizedBox(width: GVSpacing.xs),
                              Flexible(
                                child: Text(
                                  st.curSpace.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GVTxt.xs(c, weight: FontWeight.w600, color: c.txt),
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: c.mut),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                GVMonthStepper(ym: st.ym, onShift: st.shiftMonth),
              ],
            ),
            const SizedBox(height: GVSpacing.s24 + 2),

            // 2. Calm Balance Hero
            HomeHeroSection(
              state: st,
              quickController: widget.quickController,
              onSubmitQuickEntry: widget.onSubmitQuickEntry,
              onOpenSheet: widget.onOpenSheet,
              onOpenFilteredMovements: widget.onNavigateMovements != null
                  ? _openFilteredMovements
                  : null,
            ),
            const SizedBox(height: GVSpacing.lg + 2),

            // 2b. Liquid Balance vs Total Debt KPI Snapshot
            if (st.spaceAccounts.isNotEmpty ||
                st.spaceCreditCards.isNotEmpty ||
                st.spaceLoans.isNotEmpty) ...[
              HomeKpiSection(
                state: st,
                onTapLiquid: _jumpToAccounts,
                onTapDebt: () => _jumpToAccounts(focusDebt: true),
              ),
              const SizedBox(height: GVSpacing.lg + 2),
            ],

            // 3. Pending & Recent Activity
            HomeActivitySection(
              state: st,
              pendingIncome: pendingIncome,
              pendingExpenses: pend,
              recent: recent,
              onOpenSheet: widget.onOpenSheet,
              onSeeAllMovements: widget.onNavigateMovements != null
                  ? () => _openFilteredMovements(MovementFilter.all)
                  : null,
              onJumpToDebt: () => _jumpToAccounts(focusDebt: true),
            ),

            // 4. Monthly Overview (Categorías | Tendencia | Cuentas)
            HomeOverviewSection(
              state: st,
              summaryTab: _summaryTab,
              onTabChanged: (next) => setState(() => _summaryTab = next),
              summaryKey: _summaryKey,
              debtKey: _debtKey,
              byCat: byCat,
              catEntries: catEntries,
              maxCat: maxCat,
              byAcct: byAcct,
            ),
          ],
        ),
      ),
    );
  }
}
