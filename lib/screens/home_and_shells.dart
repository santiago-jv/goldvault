import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/gold_theme.dart';
import '../widgets/gv_components.dart';
import '../widgets/gv_motion.dart';
import 'goals_tab.dart';
import 'home_tab.dart';
import 'movement_sheet.dart';
import 'movements_tab.dart';
import 'settings_tab.dart';

export 'account_screens.dart';
export 'movement_sheet.dart';

/// Root navigation shell coordinating the four primary views, frosted glass dock,
/// quick-entry workflow, and sync status banner.
class GoldVaultShell extends StatefulWidget {
  final GoldVaultState state;
  final int initialTab;

  const GoldVaultShell({super.key, required this.state, this.initialTab = 0});

  @override
  State<GoldVaultShell> createState() => _GoldVaultShellState();
}

class _GoldVaultShellState extends State<GoldVaultShell> with WidgetsBindingObserver {
  late int tabIndex = widget.initialTab;
  int _prevTabIndex = 0;
  final TextEditingController _quickCtrl = TextEditingController();
  final TextEditingController _customBankCtrl = TextEditingController();

  void _selectTab(int next) {
    if (next == tabIndex) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _prevTabIndex = tabIndex;
      tabIndex = next;
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _quickCtrl.dispose();
    _customBankCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.state.refreshAndroidPermission();
      widget.state.syncAll();
    }
  }

  void _openMovementSheet({MovementModel? editing, MovementModel? prefilled}) {
    if (editing != null && editing.isSpecializedType) {
      final c = GVColors.of(context);
      final typeLabel = switch (editing.typeEnum) {
        MovementType.transfer => 'Transferencia',
        MovementType.adjustment => 'Ajuste de saldo',
        MovementType.cardPayment => 'Pago de tarjeta',
        MovementType.loanPayment => 'Pago de préstamo',
        _ => editing.typeEnum.labelEs,
      };
      final typeColor = switch (editing.typeEnum) {
        MovementType.transfer => c.blue,
        MovementType.adjustment => c.mut,
        MovementType.cardPayment || MovementType.loanPayment => c.acc,
        _ => c.acc,
      };
      final amountText = editing.typeEnum == MovementType.adjustment
          ? formatAdjustmentAmount(editing)
          : formatMoney(editing.amount);
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: c.card,
        showDragHandle: true,
        useSafeArea: true,
        constraints: const BoxConstraints(maxWidth: 520),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (sheetCtx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: GVPillBadge(label: typeLabel, color: typeColor),
                ),
                const SizedBox(height: 12),
                Text(
                  editing.desc.isEmpty ? 'Detalle del movimiento' : editing.desc,
                  style: GVTxt.h2(c),
                ),
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    amountText,
                    style: GVTxt.display(
                      c,
                      color:
                          editing.typeEnum == MovementType.adjustment &&
                              (editing.signedAmount ?? 0) > 0
                          ? c.green
                          : c.txt,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  [
                    shortDateEs(editing.date),
                    ?editing.account,
                    if (editing.typeEnum == MovementType.transfer && editing.source != null)
                      '→ ${editing.source}',
                  ].join(' · '),
                  style: GVTxt.sm(c, color: c.mut),
                ),
                const SizedBox(height: 16),
                Text(
                  'Este registro está vinculado a un saldo. Para evitar descuadres, aquí solo puedes consultarlo.',
                  style: GVTxt.xs(c, color: c.mut),
                ),
                const SizedBox(height: 20),
                GVPillButton(
                  label: 'Entendido',
                  variant: GVPillButtonVariant.secondary,
                  onPressed: () => Navigator.pop(sheetCtx),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: GVMotion.medium,
              reverseDuration: Duration(milliseconds: 210),
              curve: GVMotion.standard,
              reverseCurve: Curves.easeInCubic,
            ),
      builder: (_) => MovementSheet(state: widget.state, editing: editing, prefilled: prefilled),
    );
  }

  void _submitQuickEntry() {
    final raw = _quickCtrl.text.trim();
    if (raw.isEmpty) {
      _openMovementSheet();
      return;
    }
    final pre = widget.state.parseQuickEntry(raw);
    _quickCtrl.clear();
    _openMovementSheet(prefilled: pre);
  }

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final st = widget.state;

    final wide = MediaQuery.sizeOf(context).width >= 920;
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        final content = ConstrainedBox(
          constraints: BoxConstraints(maxWidth: wide ? 780 : 580),
          child: Column(
            children: [
              if (!st.isOnline || st.syncError != null || st.hasPendingSync)
                GVSyncBanner(state: st),
              Expanded(
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 230),
                  switchInCurve: GVMotion.standard,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final forward = tabIndex >= _prevTabIndex;
                    final beginX = forward ? 0.03 : -0.03;
                    final slide = Tween<Offset>(
                      begin: Offset(beginX, 0),
                      end: Offset.zero,
                    ).animate(animation);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: slide,
                        child: RepaintBoundary(child: child),
                      ),
                    );
                  },
                  child: KeyedSubtree(
                    key: ValueKey<int>(tabIndex),
                    child: switch (tabIndex) {
                      0 => HomeTab(
                        state: st,
                        quickController: _quickCtrl,
                        onSubmitQuickEntry: _submitQuickEntry,
                        onOpenSheet: _openMovementSheet,
                        onNavigateMovements: () => _selectTab(1),
                      ),
                      1 => MovementsTab(state: st, onOpenSheet: _openMovementSheet),
                      2 => GoalsTab(state: st),
                      _ => SettingsTab(
                        state: st,
                        customBankController: _customBankCtrl,
                        onNavigateHome: () => _selectTab(0),
                      ),
                    },
                  ),
                ),
              ),
            ],
          ),
        );
        return Scaffold(
          backgroundColor: c.bg,
          body: SafeArea(
            bottom: wide,
            child: Align(
              alignment: Alignment.topCenter,
              child: wide
                  ? ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1060),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _DesktopNavigation(
                            selected: tabIndex,
                            onSelect: _selectTab,
                            onAdd: () => _openMovementSheet(),
                          ),
                          VerticalDivider(width: 1, thickness: 1, color: c.line),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                              child: content,
                            ),
                          ),
                        ],
                      ),
                    )
                  : content,
            ),
          ),
          bottomNavigationBar: wide
              ? null
              : GVGlassDock(
                  selectedIndex: tabIndex,
                  onSelect: _selectTab,
                  onAdd: () => _openMovementSheet(),
                ),
        );
      },
    );
  }
}

class _DesktopNavigation extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  const _DesktopNavigation({required this.selected, required this.onSelect, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    const sections = [
      (Icons.home_rounded, 'Inicio'),
      (Icons.format_list_bulleted_rounded, 'Movimientos'),
      (Icons.track_changes_rounded, 'Metas'),
      (Icons.tune_rounded, 'Ajustes'),
    ];
    return SizedBox(
      width: 244,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 28, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: GoldVaultLogo(fontSize: GVTxt.fsH2),
            ),
            const SizedBox(height: 32),
            for (final (index, item) in sections.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Semantics(
                  selected: selected == index,
                  button: true,
                  child: Material(
                    animationDuration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : GVMotion.fast,
                    color: selected == index ? c.acc.withValues(alpha: 0.14) : Colors.transparent,
                    borderRadius: BorderRadius.circular(GVRadius.control),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(GVRadius.control),
                      onTap: () => onSelect(index),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(item.$1, size: 21, color: selected == index ? c.acc : c.mut),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.$2,
                                style: GVTxt.body(
                                  c,
                                  weight: selected == index ? FontWeight.w700 : FontWeight.w500,
                                  color: selected == index ? c.txt : c.mut,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 20),
            GVPillButton(
              label: 'Nuevo movimiento',
              leading: Icon(Icons.add_rounded, size: 18, color: c.ink),
              onPressed: onAdd,
              compact: true,
            ),
          ],
        ),
      ),
    );
  }
}
