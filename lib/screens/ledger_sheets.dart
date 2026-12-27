import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/models.dart';
import '../services/analytics_service.dart';
import '../state/app_state.dart';
import '../theme/gold_theme.dart';
import '../widgets/gv_components.dart';
import 'space_modals.dart';

/// Displays the cycle free-cash projection breakdown modal sheet.
void showCycleBreakdownSheet(BuildContext context, GoldVaultState st) {
  final c = GVColors.of(context);
  final useReal = st.showRealAvailableHero;
  final lines = useReal
      ? [
          ('Saldo en bancos (excl. ahorros)', st.totalLiquidBalanceCop - st.savingsBalanceCop),
          ('Cuotas de crédito sin cajita', -st.uncoveredLoanPaymentsTotal),
          ('Pendientes del ciclo', -st.cyclePendingExpenseOnlyTotal),
          ('Deuda en tarjetas de crédito', -st.creditCardsDebtCop),
        ]
      : [
          ('Ingresos recibidos', st.monthIncome),
          ('Ingresos por recibir', st.pendingIncomeTotal),
          ('Gastos pagados', -st.monthExpense),
          ('Ahorro realizado', -st.monthSaving),
          ('Pagos de deuda', -st.monthDebtPayments),
          ('Cuotas programadas', -st.scheduledLoanPaymentsTotal),
          ('Gastos y ahorros pendientes', -st.pendingExpenseTotal),
        ];
  final total = st.heroPrimaryAmount;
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
            Row(
              children: [
                Expanded(child: Text('Cómo se calcula', style: GVTxt.h2(c))),
                IconButton(
                  tooltip: 'Compartir resumen sin montos',
                  icon: Icon(Icons.ios_share_rounded, size: 20, color: c.mut),
                  onPressed: () {
                    final inc = st.monthIncome + st.pendingIncomeTotal;
                    final savedPct = inc > 0 ? ((st.monthSaving * 100) / inc).round() : 0;
                    final spentPct = inc > 0 ? ((st.monthExpense * 100) / inc).round() : 0;
                    final summaryText = inc > 0
                        ? 'Mi ciclo en GoldVault ($range): $spentPct% en gastos · $savedPct% ahorrado. Claridad sobre tu dinero en https://goldvault-app.vercel.app'
                        : 'Organizando mi ciclo financiero ($range) con GoldVault — https://goldvault-app.vercel.app';
                    AnalyticsService.instance.track(
                      AnalyticsEvent.recapShared,
                      properties: {'has_income': inc > 0},
                    );
                    SharePlus.instance.share(ShareParams(text: summaryText));
                  },
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('$range · ${CurrencyCode.cop.wireValue}', style: GVTxt.sm(c, color: c.mut)),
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
            Text(useReal ? 'Disponible real' : 'Libre al cierre', style: GVTxt.sm(c, color: c.mut)),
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
              useReal
                  ? 'Calculado desde tu saldo real en bancos (a la TRM del día), descontando ahorros, cuotas sin cajita que las respalde, tarjetas y los pendientes con fecha dentro del ciclo.'
                  : 'Esta proyección excluye el saldo anterior y las transferencias entre tus cuentas.',
              style: GVTxt.sm(c, color: c.mut),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: GVPillButton(
                    label: 'Cambiar ciclo',
                    variant: GVPillButtonVariant.secondary,
                    onPressed: () {
                      Navigator.pop(sheet);
                      showCycleStartDaySheet(context, st);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GVPillButton(label: 'Entendido', onPressed: () => Navigator.pop(sheet)),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Modal bottom sheet for creating or editing a tracked bank account or savings pocket.
void showAccountEditorSheet(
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
  final notesCtrl = TextEditingController(text: editing?.notes ?? '');
  var acctType = editing?.typeEnum ?? AccountType.bank;
  var currency = editing?.currencyEnum ?? CurrencyCode.cop;
  var excluded = editing?.excluded ?? false;
  String? earmarkedLoanId = editing?.earmarkedLoanId;
  final spaceLoansList = st.spaceLoans.where((l) => l.balance > 0).toList();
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
                GVTextField(controller: nameCtrl, hintText: 'Nombre (ej: Nu Bank, Bolsillo Viaje)'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final typeOpt in AccountType.values)
                      ChoiceChip(
                        label: Text(typeOpt.labelEs),
                        selected: acctType == typeOpt,
                        onSelected: (_) => setSheetState(() => acctType = typeOpt),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                GVSegmentedControl<CurrencyCode>(
                  value: currency,
                  compact: true,
                  items: [for (final ccy in CurrencyCode.values) (ccy, ccy.wireValue)],
                  onChanged: (next) => setSheetState(() => currency = next),
                ),
                const SizedBox(height: 12),
                GVTextField(
                  controller: balCtrl,
                  hintText: 'Saldo actual (ej: 500000)',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                if (acctType.supportsYield) ...[
                  const SizedBox(height: 12),
                  GVTextField(
                    controller: rateCtrl,
                    hintText: 'Rendimiento % E.A. (opcional, ej: 11.5)',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ],
                if (acctType.isSavingsLike && spaceLoansList.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    '¿RESPALDA LA CUOTA DE UN CRÉDITO?',
                    style: GVTxt.xs2(
                      c,
                      color: c.tertiary,
                      weight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Así la cuota no se descuenta dos veces de tu Disponible real.',
                    style: GVTxt.xs(c, color: c.mut),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('Ninguno'),
                        selected: earmarkedLoanId == null || earmarkedLoanId!.isEmpty,
                        onSelected: (_) => setSheetState(() => earmarkedLoanId = null),
                      ),
                      for (final ln in spaceLoansList)
                        ChoiceChip(
                          label: Text(ln.name),
                          selected: earmarkedLoanId == ln.id || earmarkedLoanId == ln.name,
                          onSelected: (_) => setSheetState(() => earmarkedLoanId = ln.id),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                GVTextField(
                  controller: notesCtrl,
                  hintText: 'Nota (opcional, ej: dinero de un tercero)',
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Excluir del total líquido',
                            style: GVTxt.sm(c, weight: FontWeight.w600, color: c.txt),
                          ),
                          Text(
                            'Útil si guardas dinero que no es tuyo',
                            style: GVTxt.xs(c, color: c.mut),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: excluded,
                      activeTrackColor: c.acc,
                      onChanged: (v) => setSheetState(() => excluded = v),
                    ),
                  ],
                ),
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
                          final rawNotes = notesCtrl.text.trim();
                          setSheetState(() => saving = true);
                          try {
                            if (editing == null) {
                              await st.createAccount(
                                name: cleanName,
                                type: acctType.wireValue,
                                currency: currency.wireValue,
                                balance: bal,
                                annualRate: (rate != null && rate >= 0 && rate <= 100)
                                    ? rate
                                    : null,
                                excluded: excluded,
                                notes: rawNotes.isNotEmpty ? rawNotes : null,
                                earmarkedLoanId: acctType.isSavingsLike ? earmarkedLoanId : null,
                              );
                            } else {
                              await st.updateAccount(
                                accountId: editing.id,
                                name: cleanName,
                                type: acctType.wireValue,
                                currency: currency.wireValue,
                                balance: bal,
                                annualRate: (rate != null && rate >= 0 && rate <= 100)
                                    ? rate
                                    : null,
                                clearAnnualRate: acctType.supportsYield && rawRate.isEmpty,
                                excluded: excluded,
                                notes: rawNotes.isNotEmpty ? rawNotes : null,
                                clearNotes: rawNotes.isEmpty,
                                earmarkedLoanId: acctType.isSavingsLike ? earmarkedLoanId : null,
                                clearEarmarkedLoan:
                                    !acctType.isSavingsLike ||
                                    earmarkedLoanId == null ||
                                    earmarkedLoanId!.isEmpty,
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
    notesCtrl.dispose();
  });
}

/// Modal bottom sheet for configuring loan balance, installment, term, rate, and payment day.
void showEditLoanSheet(BuildContext context, GVColors c, GoldVaultState st, LoanItem loan) {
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
                          final bal = double.tryParse(balanceCtrl.text.trim().replaceAll(',', '.'));
                          final cuota = double.tryParse(cuotaCtrl.text.trim().replaceAll(',', '.'));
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
                              termMonths: (term != null && term >= 1 && term <= 480) ? term : null,
                              annualRate: (rate != null && rate >= 0 && rate <= 200) ? rate : null,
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

/// Modal bottom sheet for editing credit card limit, cut/due days, minimum payment, and APR.
void showEditCardSheet(BuildContext context, GVColors c, GoldVaultState st, CreditCardItem card) {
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
