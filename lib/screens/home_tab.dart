import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/gold_theme.dart';
import '../widgets/charts.dart';
import '../widgets/gv_components.dart';
import '../widgets/gv_motion.dart';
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
  String _summaryTab = 'categories'; // 'categories' | 'trend' | 'accounts'
  final _summaryKey = GlobalKey();
  final _debtKey = GlobalKey();

  void _jumpToAccounts({bool focusDebt = false}) {
    setState(() => _summaryTab = 'accounts');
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
    final pend = st.pendingMovements;
    final pendingIncome = st.pendingIncomeMovements.take(4).toList();

    // Keep only the four newest paid rows. Never sort the entire ledger on a rebuild.
    final recent = <MovementModel>[];
    final byCat = <String, int>{};
    final byAcct = <String, int>{};
    for (final m in st.monthMovements) {
      if (m.status != 'paid') continue;
      final position = recent.indexWhere((other) => other.date.compareTo(m.date) < 0);
      if (position >= 0 || recent.length < 4) {
        recent.insert(position < 0 ? recent.length : position, m);
        if (recent.length > 4) recent.removeLast();
      }
      if (m.type == 'expense' && _summaryTab == 'categories') {
        final cat = m.category ?? 'Otros';
        byCat[cat] = (byCat[cat] ?? 0) + m.amount;
      }
      if (_summaryTab == 'accounts' &&
          (m.type == 'expense' || m.type == 'saving') &&
          m.paymentMethod == 'account') {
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
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Minimal Top Bar: Space selector + Month stepper
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: InkWell(
                    onTap: () => showSpacesSheet(context, st),
                    borderRadius: BorderRadius.circular(GVRadius.pill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: c.card,
                        borderRadius: BorderRadius.circular(GVRadius.pill),
                        border: Border.all(color: c.line),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.account_balance_wallet_outlined, size: 15, color: c.txt),
                          const SizedBox(width: 6),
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
                GVMonthStepper(ym: st.ym, onShift: st.shiftMonth),
              ],
            ),
            const SizedBox(height: 26),

            // 2. Open, Calm Balance Hero (Revolut / Copilot / Apple Wallet style)
            _buildCalmHero(context, c, st),
            const SizedBox(height: 22),

            // 2b. Real Ledger Snapshot (Liquid Balance vs Total Debt)
            if (st.spaceAccounts.isNotEmpty ||
                st.spaceCreditCards.isNotEmpty ||
                st.spaceLoans.isNotEmpty) ...[
              _buildLedgerSnapshot(c, st),
              const SizedBox(height: 22),
            ],

            // 2c. Pending Income (only when non-empty)
            if (pendingIncome.isNotEmpty) ...[
              _sectionLabel(
                c,
                'Ingresos por recibir',
                trailing: GVPillBadge(label: formatMoney(st.pendingIncomeTotal), color: c.green),
              ),
              const SizedBox(height: 8),
              GVCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Column(
                  children: pendingIncome.asMap().entries.map((entry) {
                    return GVMovementRow(
                      state: st,
                      movement: entry.value,
                      onTap: () => widget.onOpenSheet(editing: entry.value),
                      showDivider: entry.key < pendingIncome.length - 1,
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 22),
            ],

            // 3. Pending payments & scheduled loan installments (only when non-empty)
            if (pend.isNotEmpty || st.scheduledLoanPayments.isNotEmpty) ...[
              _sectionLabel(
                c,
                'Pendiente por pagar',
                trailing: GVPillBadge(
                  label: formatMoney(st.pendingExpenseTotal + st.scheduledLoanPaymentsTotal),
                  color: c.amber,
                ),
              ),
              const SizedBox(height: 8),
              GVCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Column(
                  children: [
                    ...st.scheduledLoanPayments.asMap().entries.map((entry) {
                      final item = entry.value;
                      final showDiv =
                          entry.key < st.scheduledLoanPayments.length - 1 || pend.isNotEmpty;
                      return _buildScheduledLoanRow(
                        c,
                        item.loan,
                        item.dueDate,
                        item.amount,
                        showDiv,
                      );
                    }),
                    ...pend.take(4).toList().asMap().entries.map((entry) {
                      return GVMovementRow(
                        state: st,
                        movement: entry.value,
                        onTap: () => widget.onOpenSheet(editing: entry.value),
                        showDivider: entry.key < pend.take(4).length - 1,
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 22),
            ],

            // 5. Recent Activity (Revolut / Apple Wallet style)
            if (recent.isNotEmpty) ...[
              _sectionLabel(
                c,
                'Actividad reciente',
                trailing: widget.onNavigateMovements != null
                    ? InkWell(
                        onTap: widget.onNavigateMovements,
                        borderRadius: BorderRadius.circular(GVRadius.pill),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          child: Text(
                            'Ver todos',
                            style: GVTxt.xs(c, weight: FontWeight.w600, color: c.blue),
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 8),
              GVCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Column(
                  children: recent.asMap().entries.map((entry) {
                    return GVMovementRow(
                      state: st,
                      movement: entry.value,
                      onTap: () => widget.onOpenSheet(editing: entry.value),
                      showDivider: entry.key < recent.length - 1,
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 22),
            ],

            // 6. Clean Monthly Overview (Categorías | Tendencia | Cuentas)
            GVFadeSlideIn(
              index: 2,
              child: Column(
                key: _summaryKey,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel(c, 'Resumen'),
                  const SizedBox(height: 8),
                  GVCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GVSegmentedControl<String>(
                          value: _summaryTab,
                          items: const [
                            ('categories', 'Categorías'),
                            ('trend', 'Tendencia'),
                            ('accounts', 'Cuentas'),
                          ],
                          onChanged: (next) => setState(() => _summaryTab = next),
                        ),
                        const SizedBox(height: 16),
                        AnimatedSize(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : GVMotion.medium,
                          curve: GVMotion.standard,
                          alignment: Alignment.topCenter,
                          child: AnimatedSwitcher(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 240),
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
                              key: ValueKey<String>('$_summaryTab-${st.ym}'),
                              child: _summaryTab == 'categories'
                                  ? _buildCategoriesView(c, st, byCat, catEntries, maxCat)
                                  : _summaryTab == 'trend'
                                  ? TrendChartWidget(
                                      spaceMovements: st.spaceMovements,
                                      currentYm: st.ym,
                                      cycleStartDay: st.curSpace.cycleStartDay,
                                    )
                                  : _buildAccountsView(c, st, byAcct),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(GVColors c, String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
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

  void _showBreakdown(BuildContext context, GoldVaultState st) {
    final c = GVColors.of(context);
    final lines = [
      ('Ingresos recibidos', st.monthIncome),
      ('Ingresos por recibir', st.pendingIncomeTotal),
      ('Gastos pagados', -st.monthExpense),
      ('Ahorro realizado', -st.monthSaving),
      ('Pagos de deuda', -st.monthDebtPayments),
      ('Cuotas programadas', -st.scheduledLoanPaymentsTotal),
      ('Gastos y ahorros pendientes', -st.pendingExpenseTotal),
    ];
    final total = st.monthProjectedFreeCash;
    final range = cycleRangeLabel(st.cycleFrom, st.cycleTo);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: c.card,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 520),
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Cómo se calcula', style: GVTxt.h2(c)),
              const SizedBox(height: 4),
              Text('$range · COP', style: GVTxt.sm(c, color: c.mut)),
              const SizedBox(height: 18),
              for (final (label, amount) in lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(child: Text(label, style: GVTxt.sm(c))),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              formatMoney(amount),
                              style: GVTxt.body(
                                c,
                                weight: FontWeight.w600,
                                tabular: true,
                                color: amount > 0 ? c.green : c.txt,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Divider(height: 28, color: c.lineStrong),
              Text('Libre al cierre', style: GVTxt.sm(c, color: c.mut)),
              FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Text(
                  formatMoney(total),
                  style: GVTxt.display(c, color: total < 0 ? c.red : c.txt),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Esta proyección excluye el saldo anterior y las transferencias entre tus cuentas.',
                style: GVTxt.sm(c, color: c.mut),
              ),
              const SizedBox(height: 20),
              GVPillButton(label: 'Entendido', onPressed: () => Navigator.pop(sheet)),
            ],
          ),
        ),
      ),
    );
  }

  /// Open, calm balance hero with smoothly rolling currency figures and tactile pills.
  Widget _buildCalmHero(BuildContext context, GVColors c, GoldVaultState st) {
    return GVFadeSlideIn(
      index: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tooltip(
            message: 'Ver cálculo',
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _showBreakdown(context, st),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        st.usesCustomCycle
                            ? 'Libre al cierre (${cycleRangeLabel(st.cycleFrom, st.cycleTo)})'
                            : 'Libre este mes',
                        style: GVTxt.sm(c, weight: FontWeight.w500, color: c.mut),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.info_outline_rounded, size: 16, color: c.mut),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: GVAnimatedMoney(
              amount: st.monthProjectedFreeCash,
              style: GVTxt.display(
                c,
                color: st.monthProjectedFreeCash < 0 ? c.red : c.txt,
              ).copyWith(fontSize: 42, letterSpacing: -1.6),
            ),
          ),
          if (st.scheduledLoanPaymentsTotal > 0 || st.pendingExpenseTotal > 0) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (st.scheduledLoanPaymentsTotal > 0)
                  GVPillBadge(
                    label: 'Cuota crédito ${formatMoney(st.scheduledLoanPaymentsTotal)}',
                    color: c.amber,
                  ),
                if (st.pendingExpenseTotal > 0)
                  GVPillBadge(
                    label: 'Pendientes ${formatMoney(st.pendingExpenseTotal)}',
                    color: c.blue,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          // Clean inline metric strip separated by delicate hairlines
          IntrinsicHeight(
            child: Row(
              children: [
                _inlineMetric(c, 'Ingresos', st.monthIncome, Icons.south_west_rounded, c.green),
                VerticalDivider(width: 24, thickness: 1, color: c.line),
                _inlineMetric(c, 'Gastos', st.monthExpense, Icons.north_east_rounded, c.red),
                VerticalDivider(width: 24, thickness: 1, color: c.line),
                _inlineMetric(c, 'Ahorro', st.monthSaving, Icons.savings_outlined, c.blue),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Revolut-style minimalist action pills with tactile spring press
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (MediaQuery.sizeOf(context).width < 920)
                _actionPill(
                  c,
                  icon: Icons.add_rounded,
                  label: 'Registrar',
                  primary: true,
                  onTap: () => widget.onOpenSheet(),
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

  Widget _inlineMetric(GVColors c, String label, int amount, IconData icon, Color iconColor) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: iconColor),
              const SizedBox(width: 4),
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
    return GVSpringTap(
      onTap: onTap,
      pressedScale: 0.95,
      haptic: true,
      child: Material(
        color: bg,
        shape: StadiumBorder(side: primary ? BorderSide.none : BorderSide(color: c.line)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: GVTxt.xs(c, weight: FontWeight.w600, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showQuickEntrySheet(BuildContext context, GVColors c) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final bottom = MediaQuery.of(sheetCtx).viewInsets.bottom;
        return Container(
          padding: EdgeInsets.fromLTRB(20, 14, 20, bottom + 24),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.lineStrong,
                    borderRadius: BorderRadius.circular(GVRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Registro rápido', style: GVTxt.h3(c)),
              const SizedBox(height: 4),
              Text('Escribe el gasto como hablas y lo prellenamos por ti.', style: GVTxt.xs(c)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: GVTextField(
                      controller: widget.quickController,
                      hintText: 'Ej: 20 mil almuerzo en nequi',
                      prefixIcon: Icons.bolt_rounded,
                      onSubmitted: (_) {
                        Navigator.pop(sheetCtx);
                        widget.onSubmitQuickEntry();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: c.acc,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        widget.onSubmitQuickEntry();
                      },
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.arrow_upward_rounded, color: c.ink, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showFrequentsSheet(BuildContext context, GVColors c, GoldVaultState st) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.lineStrong,
                    borderRadius: BorderRadius.circular(GVRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Pagos frecuentes', style: GVTxt.h3(c)),
              const SizedBox(height: 4),
              Text('Toca uno para registrarlo al instante en este mes.', style: GVTxt.xs(c)),
              const SizedBox(height: 14),
              ...st.curSpace.frequents.take(8).toList().asMap().entries.map((entry) {
                final idx = entry.key;
                final f = entry.value;
                final showDiv = idx < st.curSpace.frequents.take(8).length - 1;
                return Column(
                  children: [
                    InkWell(
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        final mv = MovementModel(
                          id: genId('mv'),
                          space: st.curSpace.id,
                          date: todayIso(),
                          type: 'expense',
                          desc: f.desc,
                          amount: f.amount,
                          category: f.category,
                          account: f.account,
                          status: 'paid',
                        );
                        await st.saveMovement(mv);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Registrado: ${f.desc} ${formatMoney(f.amount)}'),
                            ),
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
                        child: Row(
                          children: [
                            GVSquircleIcon(
                              size: 36,
                              child: Icon(categoryIconData(f.category), size: 17, color: c.txt),
                            ),
                            const SizedBox(width: 12),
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
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoriesView(
    GVColors c,
    GoldVaultState st,
    Map<String, int> byCat,
    List<MapEntry<String, int>> catEntries,
    int maxCat,
  ) {
    if (catEntries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Center(child: Text('Sin gastos registrados este mes.', style: GVTxt.xs(c))),
      );
    }
    return Column(
      children: [
        DonutChartWidget(byCat: byCat, totalExpense: st.monthExpense),
        ...catEntries.take(6).toList().asMap().entries.map((item) {
          final e = item.value;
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
                  radius: 10,
                  backgroundColor: catCol.withValues(alpha: c.isDark ? 0.14 : 0.10),
                  borderColor: catCol.withValues(alpha: c.isDark ? 0.26 : 0.20),
                  child: Icon(categoryIconData(e.key), size: 17, color: catCol),
                ),
                const SizedBox(width: 12),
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
                          const SizedBox(width: 8),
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
                      const SizedBox(height: 6),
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

  Widget _buildKpiSurfaceCard(
    GVColors c, {
    required IconData icon,
    required String label,
    required int amount,
    required Color accent,
    required Color valueColor,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(GVRadius.card),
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
                  const SizedBox(width: 8),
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
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: GVAnimatedMoney(
                  amount: amount,
                  style: GVTxt.h3(c, color: valueColor).copyWith(fontSize: 21, letterSpacing: -0.6),
                ),
              ),
              const SizedBox(height: 6),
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
    );
  }

  Widget _buildLedgerSnapshot(GVColors c, GoldVaultState st) {
    final activeCount = st.spaceAccounts.where((a) => a.balance.abs() > 0.005).length;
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
            child: _buildKpiSurfaceCard(
              c,
              icon: Icons.account_balance_wallet_rounded,
              label: 'Saldo líquido',
              amount: st.totalLiquidBalanceCop,
              accent: c.green,
              valueColor: c.txt,
              subtitle: liquidSubtitle,
              onTap: _jumpToAccounts,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildKpiSurfaceCard(
              c,
              icon: Icons.credit_card_rounded,
              label: 'Deuda total',
              amount: st.totalDebtCop,
              accent: debtAccent,
              valueColor: debtAccent,
              subtitle: debtSubtitle,
              onTap: () => _jumpToAccounts(focusDebt: true),
            ),
          ),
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
        InkWell(
          onTap: () => _jumpToAccounts(focusDebt: true),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Row(
              children: [
                GVSquircleIcon(
                  size: 40,
                  backgroundColor: c.amber.withValues(alpha: 0.12),
                  borderColor: c.amber.withValues(alpha: 0.25),
                  child: Icon(Icons.account_balance_rounded, size: 18, color: c.amber),
                ),
                const SizedBox(width: 12),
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
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '−${formatMoney(amount)}',
                      style: GVTxt.body(c, weight: FontWeight.w600, color: c.txt, tabular: true),
                    ),
                    const SizedBox(height: 4),
                    GVPillBadge(label: 'Cuota crédito', color: c.amber),
                  ],
                ),
              ],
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

  String _accountTypeLabel(AccountItem acct) {
    switch (acct.type) {
      case 'pocket':
        return 'Bolsillo';
      case 'savings':
        return 'Ahorro';
      case 'wallet':
        return 'Billetera';
      case 'cash':
        return 'Efectivo';
    }
    final lower = acct.name.toLowerCase();
    if (lower.contains('bolsillo') || lower.contains('boveda') || lower.contains('bóveda')) {
      return 'Bolsillo';
    }
    if (lower.contains('efectivo') || lower.contains('cash')) return 'Efectivo';
    if (lower.contains('nequi') || lower.contains('daviplata') || lower.contains('dale')) {
      return 'Billetera';
    }
    if (lower.contains('cajita') || lower.contains('ahorro')) return 'Ahorro';
    return 'Banco';
  }

  String _formatAnnualRate(double? rate) {
    if (rate == null || rate <= 0) return '';
    return rate % 1 == 0
        ? '${rate.round()}% E.A.'
        : '${rate.toStringAsFixed(1).replaceAll('.', ',')}% E.A.';
  }

  IconData _accountTypeIcon(AccountItem acct) {
    switch (_accountTypeLabel(acct)) {
      case 'Bolsillo':
        return Icons.lock_outline_rounded;
      case 'Ahorro':
        return Icons.savings_rounded;
      case 'Efectivo':
        return Icons.payments_rounded;
      case 'Billetera':
        return Icons.account_balance_wallet_rounded;
      default:
        return Icons.account_balance_rounded;
    }
  }

  Color _accountTypeColor(AccountItem acct, GVColors c) {
    switch (_accountTypeLabel(acct)) {
      case 'Bolsillo':
        return c.green;
      case 'Ahorro':
        return c.green;
      case 'Efectivo':
        return c.amber;
      case 'Billetera':
        return c.blue;
      default:
        return c.acc;
    }
  }

  Widget _buildActiveAccountRow(GVColors c, GoldVaultState st, AccountItem acct) {
    final typeLabel = _accountTypeLabel(acct);
    final rateLabel = _formatAnnualRate(acct.annualRate);
    final metaLabel = rateLabel.isNotEmpty ? '$typeLabel · $rateLabel' : typeLabel;
    final tint = _accountTypeColor(acct, c);
    return InkWell(
      onTap: () => _showAccountSheet(context, c, st, editing: acct),
      borderRadius: BorderRadius.circular(GVRadius.control),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    acct.name,
                    style: GVTxt.sm(c, weight: FontWeight.w600, color: c.txt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    metaLabel,
                    style: GVTxt.xs2(c, color: rateLabel.isNotEmpty ? c.green : c.mut),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatCurrency(acct.balance, acct.currency),
                  style: GVTxt.body(c, weight: FontWeight.w700, tabular: true),
                ),
                if (acct.currency == 'USD') ...[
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
    );
  }

  Widget _buildActiveAccountCard(GVColors c, GoldVaultState st, AccountItem acct) {
    final rateLabel = _formatAnnualRate(acct.annualRate);
    return InkWell(
      onTap: () => _showAccountSheet(context, c, st, editing: acct),
      borderRadius: BorderRadius.circular(GVRadius.control),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.card2,
          borderRadius: BorderRadius.circular(GVRadius.control),
          border: Border.all(color: c.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    acct.name,
                    style: GVTxt.xs(c, weight: FontWeight.w600, color: c.txt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                Text(_accountTypeLabel(acct), style: GVTxt.xs2(c, color: c.mut), maxLines: 1),
              ],
            ),
            if (rateLabel.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                rateLabel,
                style: GVTxt.xs2(c, color: c.green, weight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatCurrency(acct.balance, acct.currency),
                    style: GVTxt.body(c, weight: FontWeight.w700, tabular: true),
                  ),
                ),
                if (acct.currency == 'USD') ...[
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
    );
  }

  Widget _buildAccountsView(GVColors c, GoldVaultState st, Map<String, int> byAcct) {
    final hasLedger =
        st.spaceAccounts.isNotEmpty || st.spaceCreditCards.isNotEmpty || st.spaceLoans.isNotEmpty;

    if (!hasLedger) {
      return LayoutBuilder(
        builder: (context, constraints) {
          const spacing = 10.0;
          final tileWidth = constraints.maxWidth >= 240
              ? (constraints.maxWidth - spacing) / 2
              : constraints.maxWidth;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: st.curSpace.accounts.map((acc) {
              return Container(
                width: tileWidth,
                padding: const EdgeInsets.all(14),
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
                    const SizedBox(height: 4),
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

    double copBalance(AccountItem a) => a.currency == 'USD' ? a.balance * st.fxRate : a.balance;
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
              const SizedBox(width: 8),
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
              const SizedBox(width: 6),
              InkWell(
                onTap: () => _showAccountSheet(context, c, st),
                borderRadius: BorderRadius.circular(GVRadius.pill),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    '+ Crear',
                    style: GVTxt.xs2(c, color: c.blue, weight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 460) {
                return Column(
                  children: [
                    for (var i = 0; i < activeAccounts.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _buildActiveAccountRow(c, st, activeAccounts[i]),
                    ],
                  ],
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < activeAccounts.length; i += 2) ...[
                    if (i > 0) const SizedBox(height: 10),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _buildActiveAccountCard(c, st, activeAccounts[i])),
                          if (i + 1 < activeAccounts.length) ...[
                            const SizedBox(width: 10),
                            Expanded(child: _buildActiveAccountCard(c, st, activeAccounts[i + 1])),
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
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: zeroAccounts.map((acct) {
                return InkWell(
                  onTap: () => _showAccountSheet(context, c, st, editing: acct),
                  borderRadius: BorderRadius.circular(GVRadius.control),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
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
                            text: ' · ${formatCurrency(0, acct.currency)}',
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
          const SizedBox(height: 18),
          Row(
            key: _debtKey,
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
              const SizedBox(width: 8),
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
          const SizedBox(height: 10),
          ...st.spaceCreditCards.map((card) {
            final usedRatio = card.limit > 0
                ? (card.currentBalance / card.limit).clamp(0.0, 1.0)
                : 0.0;
            final rateText = card.annualRate != null && card.annualRate! > 0
                ? (card.annualRate! % 1 == 0
                      ? card.annualRate!.round().toString()
                      : card.annualRate!.toStringAsFixed(1))
                : null;
            final metaParts = <String>[
              if (card.limit > 0) 'Cupo ${formatCurrency(card.limit, card.currency)}',
              if (card.cutDay != null) 'Corte día ${card.cutDay}',
              if (card.dueDay != null) 'Pago día ${card.dueDay}',
              if (card.minimumPayment > 0)
                'Mín. ${formatCurrency(card.minimumPayment, card.currency)}',
              if (rateText != null) 'Tasa $rateText% E.A.',
            ];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () => _showEditCardSheet(context, c, st, card),
                borderRadius: BorderRadius.circular(GVRadius.control),
                child: Container(
                  padding: const EdgeInsets.all(14),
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
                                const SizedBox(width: 8),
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
                          const SizedBox(width: 8),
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
                                const SizedBox(width: 6),
                                Icon(Icons.tune_rounded, size: 15, color: c.mut),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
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
                        const SizedBox(height: 8),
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
            );
          }),
        ],
        if (st.spaceLoans.isNotEmpty) ...[
          const SizedBox(height: 18),
          Row(
            key: st.spaceCreditCards.isEmpty ? _debtKey : null,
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
              const SizedBox(width: 8),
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
          const SizedBox(height: 10),
          ...st.spaceLoans.map((loan) {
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
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () => _showEditLoanSheet(context, c, st, loan),
                borderRadius: BorderRadius.circular(GVRadius.control),
                child: Container(
                  padding: const EdgeInsets.all(14),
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
                          const SizedBox(width: 8),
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
                                const SizedBox(width: 6),
                                Icon(Icons.tune_rounded, size: 15, color: c.mut),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        details.isNotEmpty ? details.join(' · ') : 'Configurar cuota, plazo y tasa',
                        style: GVTxt.xs2(c, color: details.isNotEmpty ? c.mut : c.blue),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      GVAnimatedProgressBar(value: paidRatio, color: c.blue, height: 4),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  void _showAccountSheet(
    BuildContext context,
    GVColors c,
    GoldVaultState st, {
    AccountItem? editing,
  }) {
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    final balCtrl = TextEditingController(
      text: editing != null
          ? (editing.balance % 1 == 0
                ? editing.balance.round().toString()
                : editing.balance.toStringAsFixed(2))
          : '',
    );
    final rateCtrl = TextEditingController(
      text: editing?.annualRate != null && editing!.annualRate! > 0
          ? (editing.annualRate! % 1 == 0
                ? editing.annualRate!.round().toString()
                : editing.annualRate!.toString())
          : '',
    );
    var acctType = editing?.type ?? 'bank';
    var currency = editing?.currency ?? 'COP';
    var saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottom = MediaQuery.of(ctx).viewInsets.bottom;
          return Container(
            padding: EdgeInsets.fromLTRB(20, 14, 20, bottom + 24),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: c.lineStrong,
                        borderRadius: BorderRadius.circular(GVRadius.pill),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    editing == null ? 'Nueva cuenta o bolsillo' : 'Editar ${editing.name}',
                    style: GVTxt.h3(c),
                  ),
                  const SizedBox(height: 14),
                  GVTextField(
                    controller: nameCtrl,
                    hintText: 'Nombre (ej: Nu Bank, Bolsillo Viaje)',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final (key, lbl) in const [
                        ('bank', 'Banco'),
                        ('savings', 'Ahorro'),
                        ('pocket', 'Bolsillo'),
                        ('wallet', 'Billetera'),
                        ('cash', 'Efectivo'),
                      ])
                        ChoiceChip(
                          label: Text(lbl),
                          selected: acctType == key,
                          onSelected: (_) => setSheetState(() => acctType = key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GVSegmentedControl<String>(
                    value: currency,
                    compact: true,
                    items: const [('COP', 'COP'), ('USD', 'USD')],
                    onChanged: (next) => setSheetState(() => currency = next),
                  ),
                  const SizedBox(height: 12),
                  GVTextField(
                    controller: balCtrl,
                    hintText: 'Saldo actual (ej: 500000)',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                  if (acctType == 'pocket' || acctType == 'savings') ...[
                    const SizedBox(height: 12),
                    GVTextField(
                      controller: rateCtrl,
                      hintText: 'Rendimiento % E.A. (opcional, ej: 11.5)',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ],
                  const SizedBox(height: 18),
                  GVPillButton(
                    label: saving
                        ? 'Guardando…'
                        : (editing == null ? 'Crear cuenta' : 'Guardar cambios'),
                    onPressed: saving
                        ? null
                        : () async {
                            final cleanName = nameCtrl.text.trim();
                            if (cleanName.isEmpty) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(content: Text('Ingresa un nombre válido.')),
                              );
                              return;
                            }
                            final bal =
                                double.tryParse(balCtrl.text.trim().replaceAll(',', '.')) ??
                                (editing?.balance ?? 0.0);
                            final rawRate = rateCtrl.text.trim();
                            final rate = rawRate.isNotEmpty
                                ? double.tryParse(rawRate.replaceAll(',', '.'))
                                : null;
                            setSheetState(() => saving = true);
                            try {
                              if (editing == null) {
                                await st.createAccount(
                                  name: cleanName,
                                  type: acctType,
                                  currency: currency,
                                  balance: bal,
                                  annualRate: (rate != null && rate >= 0 && rate <= 100)
                                      ? rate
                                      : null,
                                );
                              } else {
                                await st.updateAccount(
                                  accountId: editing.id,
                                  name: cleanName,
                                  type: acctType,
                                  currency: currency,
                                  balance: bal,
                                  annualRate: (rate != null && rate >= 0 && rate <= 100)
                                      ? rate
                                      : null,
                                  clearAnnualRate:
                                      (acctType == 'pocket' || acctType == 'savings') &&
                                      rawRate.isEmpty,
                                );
                              }
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                            } catch (e) {
                              setSheetState(() => saving = false);
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(content: Text('No se pudo guardar la cuenta: $e')),
                                );
                              }
                            }
                          },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      balCtrl.dispose();
      rateCtrl.dispose();
    });
  }

  void _showEditLoanSheet(BuildContext context, GVColors c, GoldVaultState st, LoanItem loan) {
    final balanceCtrl = TextEditingController(
      text: loan.balance > 0 ? loan.balance.round().toString() : '',
    );
    final cuotaCtrl = TextEditingController(
      text: loan.cuota != null && loan.cuota! > 0 ? loan.cuota!.round().toString() : '',
    );
    final termCtrl = TextEditingController(text: loan.termMonths?.toString() ?? '');
    final rateCtrl = TextEditingController(
      text: loan.annualRate != null && loan.annualRate! > 0
          ? (loan.annualRate! % 1 == 0
                ? loan.annualRate!.round().toString()
                : loan.annualRate!.toString())
          : '',
    );
    final dayCtrl = TextEditingController(text: loan.paymentDay?.toString() ?? '');
    final accountCtrl = TextEditingController(text: loan.account ?? '');
    var saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottom = MediaQuery.of(ctx).viewInsets.bottom;
          return Container(
            padding: EdgeInsets.fromLTRB(20, 14, 20, bottom + 24),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: c.lineStrong,
                        borderRadius: BorderRadius.circular(GVRadius.pill),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Configurar ${loan.name}', style: GVTxt.h3(c)),
                  const SizedBox(height: 4),
                  Text(
                    'Capital inicial: ${formatCurrency(loan.principal, loan.currency)}',
                    style: GVTxt.xs(c),
                  ),
                  const SizedBox(height: 14),
                  GVTextField(
                    controller: balanceCtrl,
                    hintText: 'Saldo pendiente (ej: 9500000)',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: GVTextField(
                          controller: cuotaCtrl,
                          hintText: 'Cuota mensual',
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GVTextField(
                          controller: termCtrl,
                          hintText: 'Plazo (meses)',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: GVTextField(
                          controller: rateCtrl,
                          hintText: 'Tasa E.A. % (ej: 28.5)',
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GVTextField(
                          controller: dayCtrl,
                          hintText: 'Día pago (1-31)',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GVTextField(
                    controller: accountCtrl,
                    hintText: 'Cuenta de pago (opcional, ej: Nu Bank)',
                  ),
                  const SizedBox(height: 18),
                  GVPillButton(
                    label: saving ? 'Guardando…' : 'Guardar préstamo',
                    onPressed: saving
                        ? null
                        : () async {
                            final bal = double.tryParse(
                              balanceCtrl.text.trim().replaceAll(',', '.'),
                            );
                            final cuota = double.tryParse(
                              cuotaCtrl.text.trim().replaceAll(',', '.'),
                            );
                            final term = int.tryParse(termCtrl.text.trim());
                            final rate = double.tryParse(rateCtrl.text.trim().replaceAll(',', '.'));
                            final day = int.tryParse(dayCtrl.text.trim());
                            final acct = accountCtrl.text.trim();
                            if (bal == null &&
                                cuota == null &&
                                term == null &&
                                rate == null &&
                                day == null &&
                                acct.isEmpty) {
                              Navigator.pop(sheetCtx);
                              return;
                            }
                            setSheetState(() => saving = true);
                            try {
                              await st.updateLoan(
                                loanId: loan.id,
                                balance: bal,
                                cuota: (cuota != null && cuota > 0) ? cuota : null,
                                termMonths: (term != null && term >= 1 && term <= 480)
                                    ? term
                                    : null,
                                annualRate: (rate != null && rate >= 0 && rate <= 200)
                                    ? rate
                                    : null,
                                paymentDay: (day != null && day >= 1 && day <= 31) ? day : null,
                                account: acct.isNotEmpty ? acct : null,
                              );
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                            } catch (e) {
                              setSheetState(() => saving = false);
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(content: Text('No se pudo actualizar el préstamo: $e')),
                                );
                              }
                            }
                          },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      balanceCtrl.dispose();
      cuotaCtrl.dispose();
      termCtrl.dispose();
      rateCtrl.dispose();
      dayCtrl.dispose();
      accountCtrl.dispose();
    });
  }

  void _showEditCardSheet(
    BuildContext context,
    GVColors c,
    GoldVaultState st,
    CreditCardItem card,
  ) {
    final limitCtrl = TextEditingController(
      text: card.limit > 0 ? card.limit.round().toString() : '',
    );
    final cutCtrl = TextEditingController(text: card.cutDay?.toString() ?? '');
    final dueCtrl = TextEditingController(text: card.dueDay?.toString() ?? '');
    final minCtrl = TextEditingController(
      text: card.minimumPayment > 0 ? card.minimumPayment.round().toString() : '',
    );
    final rateCtrl = TextEditingController(
      text: card.annualRate != null && card.annualRate! > 0
          ? (card.annualRate! % 1 == 0
                ? card.annualRate!.round().toString()
                : card.annualRate!.toString())
          : '',
    );
    var saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottom = MediaQuery.of(ctx).viewInsets.bottom;
          return Container(
            padding: EdgeInsets.fromLTRB(20, 14, 20, bottom + 24),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.lineStrong,
                      borderRadius: BorderRadius.circular(GVRadius.pill),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Configurar ${card.name}', style: GVTxt.h3(c)),
                const SizedBox(height: 4),
                Text(
                  'Deuda actual: ${formatCurrency(card.currentBalance, card.currency)}',
                  style: GVTxt.xs(c),
                ),
                const SizedBox(height: 14),
                GVTextField(
                  controller: limitCtrl,
                  hintText: 'Cupo total (ej: 4000000)',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: GVTextField(
                        controller: cutCtrl,
                        hintText: 'Día corte (1-31)',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GVTextField(
                        controller: dueCtrl,
                        hintText: 'Día pago (1-31)',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GVTextField(
                  controller: minCtrl,
                  hintText: 'Pago mínimo del extracto (opcional)',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                GVTextField(
                  controller: rateCtrl,
                  hintText: 'Tasa E.A. % (opcional, ej: 27.5)',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 18),
                GVPillButton(
                  label: saving ? 'Guardando…' : 'Guardar tarjeta',
                  onPressed: saving
                      ? null
                      : () async {
                          final lim = double.tryParse(limitCtrl.text.trim());
                          final cut = int.tryParse(cutCtrl.text.trim());
                          final due = int.tryParse(dueCtrl.text.trim());
                          final minPay = double.tryParse(minCtrl.text.trim());
                          final rate = double.tryParse(rateCtrl.text.trim().replaceAll(',', '.'));
                          if (lim == null &&
                              cut == null &&
                              due == null &&
                              minPay == null &&
                              rate == null) {
                            Navigator.pop(sheetCtx);
                            return;
                          }
                          setSheetState(() => saving = true);
                          try {
                            await st.updateCreditCard(
                              cardId: card.id,
                              limit: lim,
                              cutDay: (cut != null && cut >= 1 && cut <= 31) ? cut : null,
                              dueDay: (due != null && due >= 1 && due <= 31) ? due : null,
                              minimumPayment: minPay,
                              annualRate: (rate != null && rate >= 0 && rate <= 200) ? rate : null,
                            );
                            if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                          } catch (e) {
                            setSheetState(() => saving = false);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text('No se pudo actualizar la tarjeta: $e')),
                              );
                            }
                          }
                        },
                ),
              ],
            ),
          );
        },
      ),
    ).whenComplete(() {
      limitCtrl.dispose();
      cutCtrl.dispose();
      dueCtrl.dispose();
      minCtrl.dispose();
      rateCtrl.dispose();
    });
  }
}
