import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/models.dart';
import '../services/analytics_service.dart';
import '../state/app_state.dart';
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
  showGVSheet<void>(
    context: context,
    builder: (sheet) => GVSheetContainer(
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

  showGVSheet<void>(
    context: context,
    builder: (sheetCtx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        return GVSheetContainer(
          title: editing == null ? 'Nueva cuenta o bolsillo' : 'Editar ${editing.name}',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GVTextField(controller: nameCtrl, hintText: 'Nombre (ej: Nu Bank, Bolsillo Viaje)'),
              const SizedBox(height: GVSpacing.s12),
              Wrap(
                spacing: GVSpacing.xs,
                runSpacing: GVSpacing.xs,
                children: [
                  for (final typeOpt in AccountType.values)
                    GVChip(
                      label: typeOpt.labelEs,
                      selected: acctType == typeOpt,
                      compact: true,
                      onTap: () => setSheetState(() => acctType = typeOpt),
                    ),
                ],
              ),
              const SizedBox(height: GVSpacing.s12),
              GVSegmentedControl<CurrencyCode>(
                value: currency,
                compact: true,
                items: [for (final ccy in CurrencyCode.values) (ccy, ccy.wireValue)],
                onChanged: (next) => setSheetState(() => currency = next),
              ),
              const SizedBox(height: GVSpacing.s12),
              GVTextField(
                controller: balCtrl,
                hintText: 'Saldo actual (ej: 500000)',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              if (acctType.supportsYield) ...[
                const SizedBox(height: GVSpacing.s12),
                GVTextField(
                  controller: rateCtrl,
                  hintText: 'Rendimiento % E.A. (opcional, ej: 11.5)',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
              ],
              if (acctType.isSavingsLike && spaceLoansList.isNotEmpty) ...[
                const SizedBox(height: GVSpacing.s14),
                Text(
                  '¿RESPALDA LA CUOTA DE UN CRÉDITO?',
                  style: GVTxt.xs2(
                    c,
                    color: c.tertiary,
                    weight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: GVSpacing.xxs),
                Text(
                  'Así la cuota no se descuenta dos veces de tu Disponible real.',
                  style: GVTxt.xs(c, color: c.mut),
                ),
                const SizedBox(height: GVSpacing.xs + 2),
                Wrap(
                  spacing: GVSpacing.xs,
                  runSpacing: GVSpacing.xs,
                  children: [
                    GVChip(
                      label: 'Ninguno',
                      selected: earmarkedLoanId == null || earmarkedLoanId!.isEmpty,
                      compact: true,
                      onTap: () => setSheetState(() => earmarkedLoanId = null),
                    ),
                    for (final ln in spaceLoansList)
                      GVChip(
                        label: ln.name,
                        selected: earmarkedLoanId == ln.id || earmarkedLoanId == ln.name,
                        compact: true,
                        onTap: () => setSheetState(() => earmarkedLoanId = ln.id),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: GVSpacing.s12),
              GVTextField(
                controller: notesCtrl,
                hintText: 'Nota (opcional, ej: dinero de un tercero)',
              ),
              const SizedBox(height: GVSpacing.sm),
              GVToggleRow(
                title: 'Excluir del total líquido',
                subtitle: 'Útil si guardas dinero que no es tuyo',
                value: excluded,
                onChanged: (v) => setSheetState(() => excluded = v),
              ),
              const SizedBox(height: GVSpacing.md + 2),
              GVPillButton(
                label: saving
                    ? 'Guardando…'
                    : (editing == null ? 'Crear cuenta' : 'Guardar cambios'),
                onPressed: saving
                    ? null
                    : () async {
                        final cleanName = nameCtrl.text.trim();
                        if (cleanName.isEmpty) {
                          showGVToast(ctx, 'Ingresa un nombre válido.', tone: GVToastTone.warning);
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
                              annualRate: (rate != null && rate >= 0 && rate <= 100) ? rate : null,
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
                              annualRate: (rate != null && rate >= 0 && rate <= 100) ? rate : null,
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
                            showGVToast(
                              ctx,
                              'No se pudo guardar la cuenta: $e',
                              tone: GVToastTone.error,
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

  showGVSheet<void>(
    context: context,
    builder: (sheetCtx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        return GVSheetContainer(
          title: 'Configurar ${loan.name}',
          subtitle: 'Capital inicial: ${formatCurrency(loan.principal, loan.currency)}',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GVTextField(
                controller: balanceCtrl,
                hintText: 'Saldo pendiente (ej: 9500000)',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: GVSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: GVTextField(
                      controller: cuotaCtrl,
                      hintText: 'Cuota mensual',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                  const SizedBox(width: GVSpacing.sm),
                  Expanded(
                    child: GVTextField(
                      controller: termCtrl,
                      hintText: 'Plazo (meses)',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GVSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: GVTextField(
                      controller: rateCtrl,
                      hintText: 'Tasa E.A. % (ej: 28.5)',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                  const SizedBox(width: GVSpacing.sm),
                  Expanded(
                    child: GVTextField(
                      controller: dayCtrl,
                      hintText: 'Día pago (1-31)',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GVSpacing.sm),
              GVTextField(
                controller: accountCtrl,
                hintText: 'Cuenta de pago (opcional, ej: Nu Bank)',
              ),
              const SizedBox(height: GVSpacing.md + 2),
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
                            showGVToast(
                              ctx,
                              'No se pudo actualizar el préstamo: $e',
                              tone: GVToastTone.error,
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

  showGVSheet<void>(
    context: context,
    builder: (sheetCtx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        return GVSheetContainer(
          title: 'Configurar ${card.name}',
          subtitle: 'Deuda actual: ${formatCurrency(card.currentBalance, card.currency)}',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GVTextField(
                controller: limitCtrl,
                hintText: 'Cupo total (ej: 4000000)',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: GVSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: GVTextField(
                      controller: cutCtrl,
                      hintText: 'Día corte (1-31)',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: GVSpacing.sm),
                  Expanded(
                    child: GVTextField(
                      controller: dueCtrl,
                      hintText: 'Día pago (1-31)',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GVSpacing.sm),
              GVTextField(
                controller: minCtrl,
                hintText: 'Pago mínimo del extracto (opcional)',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: GVSpacing.sm),
              GVTextField(
                controller: rateCtrl,
                hintText: 'Tasa E.A. % (opcional, ej: 27.5)',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: GVSpacing.md + 2),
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
                            showGVToast(
                              ctx,
                              'No se pudo actualizar la tarjeta: $e',
                              tone: GVToastTone.error,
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
