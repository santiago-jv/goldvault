import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/gv_components.dart';

class MovementSheet extends StatefulWidget {
  final GoldVaultState state;
  final MovementModel? editing;
  final MovementModel? prefilled;

  const MovementSheet({super.key, required this.state, this.editing, this.prefilled});

  @override
  State<MovementSheet> createState() => _MovementSheetState();
}

class _MovementSheetState extends State<MovementSheet> {
  late MovementType type;
  late CurrencyCode currency;
  late TextEditingController amountCtrl;
  late TextEditingController descCtrl;
  late String? category;
  late String? account;
  late PaymentMethod paymentMethod;
  late String? source;
  late String? savingDestination;
  late String? goalId;
  late MovementStatus status;
  late String date;
  bool _busy = false;
  String? _error;
  late final double _rate;
  late final String? _owner;
  late final String _space;
  bool get _sameContext =>
      _owner == widget.state.session?.user.id && _space == widget.state.curSpace.id;

  @override
  void initState() {
    super.initState();
    final sp = widget.state.curSpace;
    final src = widget.editing ?? widget.prefilled;
    type = src?.typeEnum ?? MovementType.expense;
    _owner = widget.state.session?.user.id;
    _space = sp.id;
    final fx = src?.fx;
    currency = fx != null && CurrencyCode.fromWire(fx.ccy) == CurrencyCode.usd && fx.amount > 0
        ? CurrencyCode.usd
        : CurrencyCode.cop;
    _rate = fx != null && fx.rate.isFinite && fx.rate > 0 ? fx.rate : widget.state.fxRate;
    amountCtrl = TextEditingController(
      text: currency == CurrencyCode.usd
          ? fx!.amount.toStringAsFixed(2)
          : (src != null && src.amount > 0)
          ? src.amount.toString()
          : '',
    );
    descCtrl = TextEditingController(text: src?.desc ?? '');
    category = src?.category ?? (sp.categories.isNotEmpty ? sp.categories.first.name : 'Otros');
    paymentMethod = type == MovementType.income
        ? PaymentMethod.account
        : (src?.paymentMethodEnum ?? PaymentMethod.account);
    account = (src?.account != null && src!.account!.trim().isNotEmpty)
        ? src.account!.trim()
        : (type == MovementType.expense
              ? null
              : (paymentMethod == PaymentMethod.creditCard
                    ? (sp.creditCards.isNotEmpty ? sp.creditCards.first : null)
                    : (sp.accounts.isNotEmpty ? sp.accounts.first : null)));
    source = src?.source ?? (sp.sources.isNotEmpty ? sp.sources.first : 'Salario');
    final savAccts = _savingsDestinationAccounts();
    if (src != null && src.typeEnum == MovementType.saving) {
      savingDestination = src.source;
    } else if (savAccts.isNotEmpty) {
      final nonCuota = savAccts.where((a) {
        final hasLoan = (a.earmarkedLoanId ?? '').trim().isNotEmpty;
        final tokens = normText(a.name).split(RegExp(r'[^a-z0-9]+'));
        return !hasLoan && !tokens.contains('cuota');
      });
      savingDestination = nonCuota.isNotEmpty ? nonCuota.first.name : savAccts.first.name;
    } else {
      savingDestination = null;
    }
    goalId = src?.goalId ?? (sp.goals.isNotEmpty ? sp.goals.first.id : null);
    status = src?.statusEnum ?? MovementStatus.paid;
    date = src?.date ?? todayIso();
  }

  @override
  void dispose() {
    amountCtrl.dispose();
    descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final sp = widget.state.curSpace;
    final rawAmt = parseLedgerAmount(amountCtrl.text, currency.wireValue) ?? 0.0;
    final converted = currency == CurrencyCode.usd ? rawAmt * _rate : rawAmt;
    final valid =
        converted.isFinite &&
        converted >= 0.5 &&
        converted <= 100000000000 &&
        (currency != CurrencyCode.usd || rawAmt <= 100000000);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return GVSheetContainer(
      showHandle: true,
      withSurface: true,
      padding: EdgeInsets.fromLTRB(
        GVSpacing.lg,
        GVSpacing.s12,
        GVSpacing.lg,
        MediaQuery.of(context).viewInsets.bottom + GVSpacing.s24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Movement type segmented control (preserve specialized API ledger types)
          if (type.isSpecialized)
            Center(
              child: GVPillBadge(
                label: switch (type) {
                  MovementType.transfer => 'Transferencia entre cuentas',
                  MovementType.adjustment => 'Ajuste de saldo',
                  MovementType.cardPayment => 'Pago de tarjeta de crédito',
                  MovementType.loanPayment => 'Pago de préstamo',
                  _ => type.labelEs,
                },
                color: c.blue,
              ),
            )
          else
            GVSegmentedControl<MovementType>(
              value: type,
              items: const [
                (MovementType.expense, 'Gasto'),
                (MovementType.saving, 'Ahorro'),
                (MovementType.income, 'Ingreso'),
              ],
              onChanged: (next) => setState(() {
                type = next;
                if (next == MovementType.income && paymentMethod == PaymentMethod.creditCard) {
                  paymentMethod = PaymentMethod.account;
                  account = sp.accounts.isNotEmpty ? sp.accounts.first : 'Efectivo';
                }
              }),
            ),
          const SizedBox(height: 16),

          // Currency toggle and hero numeric amount input
          Center(
            child: Column(
              children: [
                GVSegmentedControl<CurrencyCode>(
                  value: currency,
                  compact: true,
                  items: const [(CurrencyCode.cop, 'COP'), (CurrencyCode.usd, 'USD')],
                  onChanged: (next) => setState(() => currency = next),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      currency == CurrencyCode.usd ? 'US\$' : 'COP \$',
                      style: GVTxt.h2(c, color: c.tertiary),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: IntrinsicWidth(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 28, maxWidth: 240),
                          child: GVTextField(
                            controller: amountCtrl,
                            hintText: '0',
                            isDisplayAmount: true,
                            textAlign: TextAlign.start,
                            displayStyle: GVTxt.display(c, color: c.txt).copyWith(
                              fontSize: amountCtrl.text.length > 9
                                  ? 20
                                  : amountCtrl.text.length > 6
                                  ? 26
                                  : 36,
                            ),
                            onChanged: (_) => setState(() => _error = null),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (currency == CurrencyCode.usd && valid)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: GVPillBadge(
                      label: '≈ ${formatMoney(converted)} COP · 1 USD = ${formatMoney(_rate)}',
                      color: c.acc,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Description field
          GVTextField(controller: descCtrl, hintText: 'Descripción (ej: Almuerzo, Uber, Mercado)'),
          const SizedBox(height: 16),

          // Category grid, savings goal selector, or income source selector
          if (type == MovementType.expense) ...[
            Text(
              'CATEGORÍA',
              style: GVTxt.xs2(c, color: c.tertiary, weight: FontWeight.w700, letterSpacing: 0.7),
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.0,
              children: sp.categories.map((cat) {
                final on = category == cat.name;
                final catCol = categoryColor(cat.name, c);
                return GVSpringTap(
                  onTap: () => setState(() => category = cat.name),
                  pressedScale: 0.94,
                  haptic: true,
                  child: AnimatedContainer(
                    duration: reduceMotion ? Duration.zero : GVMotion.fast,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    decoration: BoxDecoration(
                      color: on ? catCol.withValues(alpha: c.isDark ? 0.18 : 0.12) : c.card2,
                      borderRadius: BorderRadius.circular(GVRadius.control),
                      border: Border.all(color: on ? catCol : c.line, width: on ? 1.5 : 1),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          categoryIconData(cat.name),
                          size: 20,
                          color: on ? catCol : catCol.withValues(alpha: 0.72),
                        ),
                        const SizedBox(height: 5),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            cat.name,
                            maxLines: 1,
                            style: GVTxt.xs2(
                              c,
                              color: on ? c.txt : c.mut,
                              weight: on ? FontWeight.w700 : FontWeight.w500,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ] else if (type == MovementType.saving) ...[
            Text(
              'META DE AHORRO',
              style: GVTxt.xs2(c, color: c.tertiary, weight: FontWeight.w700, letterSpacing: 0.7),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: sp.goals.map((g) {
                final on = goalId == g.id;
                return _selectPill(c, g.name, on, () => setState(() => goalId = g.id));
              }).toList(),
            ),
            if (_savingsDestinationAccounts().isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'CAJITA / BOLSILLO DESTINO',
                style: GVTxt.xs2(c, color: c.tertiary, weight: FontWeight.w700, letterSpacing: 0.7),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _selectPill(
                    c,
                    'Ninguna',
                    savingDestination == null || savingDestination!.isEmpty,
                    () => setState(() => savingDestination = null),
                  ),
                  ..._savingsDestinationAccounts().map(
                    (a) => _selectPill(
                      c,
                      a.name,
                      savingDestination != null && normText(savingDestination!) == normText(a.name),
                      () => setState(() => savingDestination = a.name),
                      icon: Icons.savings_outlined,
                    ),
                  ),
                ],
              ),
            ],
          ] else if (type == MovementType.income) ...[
            Text(
              'FUENTE DE INGRESO',
              style: GVTxt.xs2(c, color: c.tertiary, weight: FontWeight.w700, letterSpacing: 0.7),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: sp.sources.map((s) {
                final on = source == s;
                return _selectPill(c, s, on, () => setState(() => source = s));
              }).toList(),
            ),
          ],
          const SizedBox(height: 14),

          // Status selector (paid / pending / planned)
          Text(
            'ESTADO',
            style: GVTxt.xs2(c, color: c.tertiary, weight: FontWeight.w700, letterSpacing: 0.7),
          ),
          const SizedBox(height: 8),
          GVSegmentedControl<MovementStatus>(
            value: status,
            items: [
              (MovementStatus.paid, MovementStatus.paid.labelEs),
              (MovementStatus.pending, MovementStatus.pending.labelEs),
              (MovementStatus.planned, MovementStatus.planned.labelEs),
              if (status == MovementStatus.cancelled)
                (MovementStatus.cancelled, MovementStatus.cancelled.labelEs),
            ],
            onChanged: (next) => setState(() => status = next),
          ),
          const SizedBox(height: 16),

          // Payment method selector: account/pocket or credit card (mandatory for expenses)
          Text(
            type == MovementType.income
                ? 'CUENTA DESTINO'
                : (type == MovementType.expense ? '¿DE DÓNDE SALIÓ EL DINERO?' : 'CUENTA ORIGEN'),
            style: GVTxt.xs2(c, color: c.tertiary, weight: FontWeight.w700, letterSpacing: 0.7),
          ),
          if (type != MovementType.income) ...[
            const SizedBox(height: 8),
            GVSegmentedControl<PaymentMethod>(
              value: paymentMethod,
              items: const [
                (PaymentMethod.account, 'Cuenta / Bolsillo'),
                (PaymentMethod.creditCard, 'Tarjeta de crédito'),
              ],
              onChanged: (next) => setState(() {
                paymentMethod = next;
                _error = null;
                if (next == PaymentMethod.creditCard) {
                  account = sp.creditCards.isNotEmpty ? sp.creditCards.first : null;
                } else {
                  account = type == MovementType.expense
                      ? null
                      : (sp.accounts.isNotEmpty ? sp.accounts.first : null);
                }
              }),
            ),
          ],
          const SizedBox(height: 10),
          if (type == MovementType.income || paymentMethod == PaymentMethod.account)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._mergedAccountNames(sp).map((acc) {
                  final acctMeta = _findAccountByName(acc);
                  final isPocket = acctMeta?.typeEnum == AccountType.pocket;
                  return _selectPill(
                    c,
                    acc,
                    account == acc,
                    () => setState(() {
                      account = acc;
                      _error = null;
                    }),
                    icon: isPocket ? Icons.lock_outline_rounded : null,
                  );
                }),
                _selectPill(
                  c,
                  '+ Nueva cuenta / bolsillo',
                  false,
                  () => _showQuickAddAccountDialog(context, sp),
                ),
              ],
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...sp.creditCards.map((card) {
                  return _selectPill(
                    c,
                    card,
                    account == card,
                    () => setState(() {
                      account = card;
                      _error = null;
                    }),
                    icon: Icons.credit_card_outlined,
                  );
                }),
                _selectPill(
                  c,
                  '+ Nueva tarjeta',
                  false,
                  () => _showQuickAddCardDialog(context, sp),
                ),
              ],
            ),
          const SizedBox(height: 20),

          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(_error!, style: GVTxt.sm(c, color: c.red)),
              ),
            ),
          // Save / delete actions
          GVPillButton(
            label: _busy ? 'Guardando…' : 'Guardar movimiento',
            onPressed: _busy
                ? null
                : () async {
                    if (_busy) return;
                    if (!_sameContext) {
                      Navigator.pop(context);
                      return;
                    }
                    final missingOrigin =
                        (type == MovementType.expense &&
                            (account == null || account!.trim().isEmpty)) ||
                        (paymentMethod == PaymentMethod.creditCard &&
                            (account == null || account!.trim().isEmpty));
                    if (!valid || descCtrl.text.trim().length > 160 || missingOrigin) {
                      setState(
                        () => _error = !valid
                            ? (currency == CurrencyCode.usd
                                  ? 'Ingresa un monto válido en USD, por ejemplo 12,50.'
                                  : 'Ingresa un monto válido en pesos, por ejemplo 25.000.')
                            : descCtrl.text.trim().length > 160
                            ? 'Usa hasta 160 caracteres en la descripción.'
                            : paymentMethod == PaymentMethod.creditCard
                            ? 'Selecciona o agrega una tarjeta.'
                            : 'Selecciona de qué cuenta, bolsillo o tarjeta salió el dinero.',
                      );
                      return;
                    }
                    setState(() => _busy = true);
                    final original = widget.editing;
                    final unchangedUsd =
                        currency == CurrencyCode.usd &&
                        original?.fx != null &&
                        CurrencyCode.fromWire(original!.fx!.ccy) == CurrencyCode.usd &&
                        original.fx!.amount == rawAmt;
                    final finalCop = unchangedUsd ? original.amount : converted.round();
                    final effectiveMethod = type == MovementType.income
                        ? PaymentMethod.account
                        : paymentMethod;
                    final effectiveAccount = (account != null && account!.trim().isNotEmpty)
                        ? account!.trim()
                        : (effectiveMethod == PaymentMethod.creditCard
                              ? 'Tarjeta de crédito'
                              : (sp.accounts.isNotEmpty ? sp.accounts.first : ''));
                    final mv = MovementModel(
                      id: widget.editing?.id ?? genId('mv'),
                      space: sp.id,
                      date: date,
                      dueDate: widget.editing?.dueDate,
                      type: type.wireValue,
                      desc: descCtrl.text.trim(),
                      amount: finalCop,
                      category: type == MovementType.expense ? category : null,
                      account: effectiveAccount,
                      paymentMethod: effectiveMethod.wireValue,
                      status: status.wireValue,
                      goalId: type == MovementType.saving ? goalId : null,
                      source: type == MovementType.saving
                          ? savingDestination
                          : (type == MovementType.income ? source : null),
                      externalRef: widget.editing?.externalRef,
                      installments: widget.editing?.installments,
                      fx: currency == CurrencyCode.usd
                          ? FxInfo(ccy: CurrencyCode.usd.wireValue, amount: rawAmt, rate: _rate)
                          : null,
                      autoBank: widget.editing?.autoBank,
                      autoRaw: widget.editing?.autoRaw,
                      autoReviewed: true,
                    );
                    await widget.state.saveMovement(mv);
                    if (context.mounted) Navigator.pop(context);
                  },
          ),
          if (widget.editing != null) ...[
            const SizedBox(height: 10),
            GVPillButton(
              label: 'Eliminar movimiento',
              variant: GVPillButtonVariant.danger,
              onPressed: _busy
                  ? null
                  : () async {
                      if (_busy || !_sameContext) return;
                      setState(() => _busy = true);
                      final original = widget.editing!;
                      final showToast = captureGVToastHandle(context);
                      final state = widget.state;
                      final owner = _owner;
                      final deletion = state.deleteMovement(original.id);
                      Navigator.pop(context);
                      showToast(
                        'Movimiento eliminado',
                        tone: GVToastTone.info,
                        actionLabel: 'Deshacer',
                        onAction: () {
                          if (owner == state.session?.user.id) state.saveMovement(original);
                        },
                      );
                      await deletion;
                    },
            ),
          ],
        ],
      ),
    );
  }

  List<AccountItem> _savingsDestinationAccounts() =>
      widget.state.spaceAccounts.where((a) => !a.excluded && a.typeEnum.isSavingsLike).toList();

  List<String> _mergedAccountNames(SpaceModel sp) {
    final seen = <String>{};
    final result = <String>[];
    for (final name in [...sp.accounts, ...widget.state.spaceAccounts.map((a) => a.name)]) {
      final clean = name.trim();
      if (clean.isEmpty) continue;
      final key = normText(clean);
      if (seen.add(key)) result.add(clean);
    }
    return result;
  }

  AccountItem? _findAccountByName(String name) {
    final target = normText(name);
    for (final a in widget.state.spaceAccounts) {
      if (normText(a.name) == target) return a;
    }
    return null;
  }

  Future<void> _showQuickAddAccountDialog(BuildContext context, SpaceModel sp) async {
    final c = GVColors.of(context);
    final nameCtrl = TextEditingController();
    final rateCtrl = TextEditingController();
    var acctType = AccountType.bank;
    String? errorMsg;

    final created = await showGVFormDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => GVDialogFrame(
          title: 'Nueva cuenta o bolsillo',
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GVTextField(controller: nameCtrl, hintText: 'Ej: Nu Bank, Bolsillo Viaje'),
                const SizedBox(height: GVSpacing.s12),
                Wrap(
                  spacing: GVSpacing.xs,
                  runSpacing: GVSpacing.xs,
                  children: [
                    for (final item in AccountType.values)
                      GVChip(
                        label: item.labelEs,
                        selected: acctType == item,
                        compact: true,
                        onTap: () => setDlgState(() => acctType = item),
                      ),
                  ],
                ),
                if (acctType.supportsYield) ...[
                  const SizedBox(height: GVSpacing.s12),
                  GVTextField(
                    controller: rateCtrl,
                    hintText: 'Rendimiento % E.A. (opcional, ej: 11.5)',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ],
                if (errorMsg != null) ...[
                  const SizedBox(height: GVSpacing.xs + 2),
                  Text(errorMsg!, style: GVTxt.xs(c, color: c.red)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancelar', style: GVTxt.sm(c, color: c.mut)),
            ),
            TextButton(
              onPressed: () async {
                final cleanName = nameCtrl.text.trim();
                if (cleanName.isEmpty) {
                  setDlgState(() => errorMsg = 'Ingresa un nombre.');
                  return;
                }
                final parsedRate = double.tryParse(rateCtrl.text.trim().replaceAll(',', '.'));
                try {
                  await widget.state.createAccount(
                    name: cleanName,
                    type: acctType.wireValue,
                    annualRate: (parsedRate != null && parsedRate >= 0 && parsedRate <= 100)
                        ? parsedRate
                        : null,
                    spaceId: sp.id,
                  );
                  if (ctx.mounted) Navigator.pop(ctx, cleanName);
                } catch (e) {
                  setDlgState(() => errorMsg = 'No se pudo crear: $e');
                }
              },
              child: Text(
                'Crear',
                style: GVTxt.sm(c, weight: FontWeight.w700, color: c.txt),
              ),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    rateCtrl.dispose();
    if (mounted && _sameContext && created != null && created.isNotEmpty) {
      setState(() {
        paymentMethod = PaymentMethod.account;
        account = created;
        _error = null;
      });
    }
  }

  Future<void> _showQuickAddCardDialog(BuildContext context, SpaceModel sp) async {
    final c = GVColors.of(context);
    final ctrl = TextEditingController();
    final created = await showGVFormDialog<String>(
      context: context,
      builder: (ctx) => GVDialogFrame(
        title: 'Nueva tarjeta de crédito',
        content: GVTextField(
          controller: ctrl,
          hintText: 'Ej: Nu Crédito, Visa Bancolombia',
          onSubmitted: (val) {
            if (val.trim().isNotEmpty) Navigator.pop(ctx, val.trim());
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancelar', style: GVTxt.sm(c, color: c.mut)),
          ),
          TextButton(
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isNotEmpty) Navigator.pop(ctx, name);
            },
            child: Text(
              'Agregar',
              style: GVTxt.sm(c, weight: FontWeight.w700, color: c.txt),
            ),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (mounted && _sameContext && created != null && created.isNotEmpty) {
      final exists = sp.creditCards.any((e) => normText(e) == normText(created));
      if (!exists) {
        sp.creditCards.add(created);
        await widget.state.pushSpace(sp);
      }
      if (mounted) {
        setState(() {
          paymentMethod = PaymentMethod.creditCard;
          account = created;
        });
      }
    }
  }

  Widget _selectPill(
    GVColors c,
    String label,
    bool selected,
    VoidCallback onTap, {
    IconData? icon,
  }) {
    return GVChip(label: label, selected: selected, leadingIcon: icon, onTap: onTap);
  }
}
