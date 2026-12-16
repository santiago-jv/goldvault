import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/gold_theme.dart';
import '../widgets/gv_components.dart';
import '../widgets/gv_motion.dart';

class MovementSheet extends StatefulWidget {
  final GoldVaultState state;
  final MovementModel? editing;
  final MovementModel? prefilled;

  const MovementSheet({super.key, required this.state, this.editing, this.prefilled});

  @override
  State<MovementSheet> createState() => _MovementSheetState();
}

class _MovementSheetState extends State<MovementSheet> {
  late String type;
  late String currency;
  late TextEditingController amountCtrl;
  late TextEditingController descCtrl;
  late String? category;
  late String? account;
  late String paymentMethod;
  late String? source;
  late String? goalId;
  late String status;
  late String date;
  bool saveFreq = false;

  @override
  void initState() {
    super.initState();
    final sp = widget.state.curSpace;
    final src = widget.editing ?? widget.prefilled;
    type = src?.type ?? 'expense';
    currency = 'COP';
    amountCtrl = TextEditingController(
      text: (src != null && src.amount > 0) ? src.amount.toString() : '',
    );
    descCtrl = TextEditingController(text: src?.desc ?? '');
    category = src?.category ?? (sp.categories.isNotEmpty ? sp.categories.first.name : 'Otros');
    paymentMethod = type == 'income' ? 'account' : (src?.paymentMethod ?? 'account');
    account =
        src?.account ??
        (paymentMethod == 'credit_card'
            ? (sp.creditCards.isNotEmpty ? sp.creditCards.first : null)
            : (sp.accounts.isNotEmpty ? sp.accounts.first : 'Efectivo'));
    source = src?.source ?? (sp.sources.isNotEmpty ? sp.sources.first : 'Salario');
    goalId = src?.goalId ?? (sp.goals.isNotEmpty ? sp.goals.first.id : null);
    status = src?.status ?? 'paid';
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
    final rawAmt = double.tryParse(amountCtrl.text.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;

    return Container(
      constraints: const BoxConstraints(maxWidth: 520),
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4.5,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: c.lineStrong,
                  borderRadius: BorderRadius.circular(GVRadius.pill),
                ),
              ),
            ),

            // Movement type segmented control (preserve specialized API ledger types)
            if (const ['transfer', 'adjustment', 'card_payment', 'loan_payment'].contains(type))
              Center(
                child: GVPillBadge(
                  label: switch (type) {
                    'transfer' => 'Transferencia entre cuentas',
                    'adjustment' => 'Ajuste de saldo',
                    'card_payment' => 'Pago de tarjeta de crédito',
                    'loan_payment' => 'Pago de préstamo',
                    _ => type,
                  },
                  color: c.blue,
                ),
              )
            else
              GVSegmentedControl<String>(
                value: type,
                items: const [('expense', 'Gasto'), ('saving', 'Ahorro'), ('income', 'Ingreso')],
                onChanged: (next) => setState(() {
                  type = next;
                  if (next == 'income' && paymentMethod == 'credit_card') {
                    paymentMethod = 'account';
                    account = sp.accounts.isNotEmpty ? sp.accounts.first : 'Efectivo';
                  }
                }),
              ),
            const SizedBox(height: 16),

            // Currency toggle and hero numeric amount input
            Center(
              child: Column(
                children: [
                  GVSegmentedControl<String>(
                    value: currency,
                    compact: true,
                    items: const [('COP', 'COP'), ('USD', 'USD')],
                    onChanged: (next) => setState(() => currency = next),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        currency == 'USD' ? 'US\$' : 'COP \$',
                        style: GVTxt.h2(c, color: c.tertiary),
                      ),
                      const SizedBox(width: 4),
                      IntrinsicWidth(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 28, maxWidth: 240),
                          child: TextField(
                            controller: amountCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            textAlign: TextAlign.start,
                            style: GVTxt.display(c, color: c.txt),
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: '0',
                              hintStyle: GVTxt.display(c, color: c.placeholder),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (currency == 'USD' && rawAmt > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: GVPillBadge(
                        label:
                            '≈ ${formatMoney(rawAmt * widget.state.fxRate)} COP · 1 USD = ${formatMoney(widget.state.fxRate)}',
                        color: c.acc,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Description field
            GVTextField(
              controller: descCtrl,
              hintText: 'Descripción (ej: Almuerzo, Uber, Mercado)',
            ),
            const SizedBox(height: 16),

            // Category grid, savings goal selector, or income source selector
            if (type == 'expense') ...[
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
                      duration: const Duration(milliseconds: 180),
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
            ] else if (type == 'saving') ...[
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
            ] else if (type == 'income') ...[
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
            GVSegmentedControl<String>(
              value: const ['paid', 'pending', 'planned'].contains(status) ? status : 'paid',
              items: const [('paid', 'Pagado'), ('pending', 'Pendiente'), ('planned', 'Planeado')],
              onChanged: (next) => setState(() => status = next),
            ),
            const SizedBox(height: 16),

            // Payment method selector: bank account or credit card
            Text(
              type == 'income' ? 'CUENTA DESTINO' : 'MÉTODO DE PAGO',
              style: GVTxt.xs2(c, color: c.tertiary, weight: FontWeight.w700, letterSpacing: 0.7),
            ),
            if (type != 'income') ...[
              const SizedBox(height: 8),
              GVSegmentedControl<String>(
                value: paymentMethod,
                items: const [
                  ('account', 'Cuenta bancaria'),
                  ('credit_card', 'Tarjeta de crédito'),
                ],
                onChanged: (next) => setState(() {
                  paymentMethod = next;
                  if (next == 'credit_card') {
                    account = sp.creditCards.isNotEmpty ? sp.creditCards.first : null;
                  } else {
                    account = sp.accounts.isNotEmpty ? sp.accounts.first : 'Efectivo';
                  }
                }),
              ),
            ],
            const SizedBox(height: 10),
            if (type == 'income' || paymentMethod == 'account')
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: sp.accounts.map((acc) {
                  return _selectPill(c, acc, account == acc, () => setState(() => account = acc));
                }).toList(),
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
                      () => setState(() => account = card),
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

            // Save / delete actions
            GVPillButton(
              label: 'Guardar movimiento',
              onPressed: () async {
                if (rawAmt <= 0) return;
                final finalCop = currency == 'USD'
                    ? (rawAmt * widget.state.fxRate).round()
                    : rawAmt.round();
                final effectiveMethod = type == 'income' ? 'account' : paymentMethod;
                final effectiveAccount = (account != null && account!.trim().isNotEmpty)
                    ? account!.trim()
                    : (effectiveMethod == 'credit_card'
                          ? 'Tarjeta de crédito'
                          : (sp.accounts.isNotEmpty ? sp.accounts.first : 'Efectivo'));
                final mv = MovementModel(
                  id: widget.editing?.id ?? genId('mv'),
                  space: sp.id,
                  date: date,
                  dueDate: widget.editing?.dueDate,
                  type: type,
                  desc: descCtrl.text.trim(),
                  amount: finalCop,
                  category: type == 'expense' ? category : widget.editing?.category,
                  account: effectiveAccount,
                  paymentMethod: effectiveMethod,
                  status: status,
                  goalId: type == 'saving' ? goalId : null,
                  source: type == 'income' ? source : widget.editing?.source,
                  externalRef: widget.editing?.externalRef,
                  installments: widget.editing?.installments,
                  fx: currency == 'USD'
                      ? FxInfo(ccy: 'USD', amount: rawAmt, rate: widget.state.fxRate)
                      : widget.editing?.fx,
                  autoBank: widget.editing?.autoBank,
                  autoRaw: widget.editing?.autoRaw,
                  autoReviewed: true,
                );
                await widget.state.saveMovement(mv, saveAsFrequent: saveFreq);
                if (context.mounted) Navigator.pop(context);
              },
            ),
            if (widget.editing != null) ...[
              const SizedBox(height: 10),
              GVPillButton(
                label: 'Eliminar movimiento',
                variant: GVPillButtonVariant.danger,
                onPressed: () async {
                  await widget.state.deleteMovement(widget.editing!.id);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showQuickAddCardDialog(BuildContext context, SpaceModel sp) async {
    final c = GVColors.of(context);
    final ctrl = TextEditingController();
    final created = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Nueva tarjeta de crédito', style: GVTxt.h3(c)),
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
    if (created != null && created.isNotEmpty) {
      final exists = sp.creditCards.any((e) => normText(e) == normText(created));
      if (!exists) {
        sp.creditCards.add(created);
        await widget.state.pushSpace(sp);
      }
      if (mounted) {
        setState(() {
          paymentMethod = 'credit_card';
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
    return GVSpringTap(
      onTap: onTap,
      pressedScale: 0.95,
      haptic: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? c.acc.withValues(alpha: 0.14) : c.card2,
          borderRadius: BorderRadius.circular(GVRadius.pill),
          border: Border.all(color: selected ? c.acc : c.line, width: selected ? 1.3 : 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: selected ? c.txt : c.mut),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: GVTxt.sm(
                c,
                weight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? c.txt : c.mut,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
