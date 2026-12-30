import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/gv_components.dart';

/// Displays an Apple-style bottom sheet for switching or creating financial spaces.
void showSpacesSheet(BuildContext context, GoldVaultState state) {
  final c = GVColors.of(context);
  final nameCtrl = TextEditingController();
  showGVSheet<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) => GVSheetContainer(
        title: 'Tus espacios',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...state.spaces.values.map((sp) {
              final isCurrent = sp.id == state.curSpace.id;
              final canDelete = state.spaces.length > 1;
              return Padding(
                padding: const EdgeInsets.only(bottom: GVSpacing.xs + 2),
                child: GVCard(
                  radius: GVRadius.control,
                  padding: const EdgeInsets.symmetric(
                    horizontal: GVSpacing.s14,
                    vertical: GVSpacing.s12,
                  ),
                  color: isCurrent ? c.accentBg : c.card2,
                  borderColor: isCurrent ? c.accentBorder : c.line,
                  onTap: () {
                    state.switchSpace(sp.id);
                    Navigator.pop(ctx);
                  },
                  child: Row(
                    children: [
                      Text(sp.emoji, style: GVTxt.h2(c)),
                      const SizedBox(width: GVSpacing.s12),
                      Expanded(
                        child: Text(
                          sp.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GVTxt.body(c, weight: FontWeight.w600),
                        ),
                      ),
                      if (isCurrent) GVPillBadge(label: 'Actual', color: c.acc),
                      if (canDelete) ...[
                        const SizedBox(width: GVSpacing.xxs),
                        IconButton(
                          tooltip: 'Eliminar espacio',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(Icons.delete_outline_rounded, size: 19, color: c.red),
                          onPressed: () async {
                            final confirmed = await showGVConfirmDialog(
                              context: ctx,
                              title: '¿Eliminar «${sp.name}»?',
                              message: 'Se eliminará este espacio y todos los registros asociados. Esta acción no se puede deshacer.',
                              confirmLabel: 'Eliminar',
                              destructive: true,
                            );
                            if (!confirmed) return;
                            try {
                              await state.deleteSpace(sp.id, force: true);
                              if (ctx.mounted) setSheetState(() {});
                            } catch (e) {
                              if (ctx.mounted) {
                                showGVToast(
                                  ctx,
                                  'No se pudo eliminar el espacio: $e',
                                  tone: GVToastTone.error,
                                );
                              }
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: GVSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: GVTextField(
                    controller: nameCtrl,
                    hintText: 'Nuevo espacio (ej: Negocio, Viaje)',
                  ),
                ),
                const SizedBox(width: GVSpacing.sm),
                GVPillButton(
                  label: 'Crear',
                  fullWidth: false,
                  compact: true,
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty) return;
                    state.createNewSpace(nameCtrl.text.trim(), '💼');
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  ).whenComplete(nameCtrl.dispose);
}

/// Displays an Apple-style bottom sheet to choose the space's financial cycle start day (1–28).
void showCycleStartDaySheet(BuildContext context, GoldVaultState state) {
  final c = GVColors.of(context);
  var selectedDay = state.curSpace.cycleStartDay.clamp(1, 28);
  showGVSheet<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final previewYm = cycleMonth(DateTime.now(), selectedDay);
        final (from, to) = cycleRangeForYm(previewYm, selectedDay);
        final previewRange = cycleRangeLabel(from, to);
        return GVSheetContainer(
          title: 'Ciclo del mes',
          subtitle: 'Elige el día en que inicia tu ciclo financiero (por ejemplo, tu día de pago).',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              GVCard(
                radius: GVRadius.control,
                color: c.card2,
                padding: const EdgeInsets.symmetric(
                  horizontal: GVSpacing.s14,
                  vertical: GVSpacing.s12,
                ),
                child: Row(
                  children: [
                    Icon(Icons.date_range_rounded, size: 18, color: c.acc),
                    const SizedBox(width: GVSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedDay == 1
                                ? 'Mes calendario (día 1)'
                                : 'Inicia el día $selectedDay de cada mes',
                            style: GVTxt.sm(c, weight: FontWeight.w600, color: c.txt),
                          ),
                          const SizedBox(height: 2),
                          Text('Ciclo actual: $previewRange', style: GVTxt.xs(c, color: c.mut)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: GVSpacing.md),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 28,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.15,
                ),
                itemBuilder: (_, index) {
                  final day = index + 1;
                  final isSelected = day == selectedDay;
                  return Material(
                    color: isSelected ? c.acc : c.card2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(GVRadius.control - 2),
                      side: BorderSide(color: isSelected ? c.acc : c.line),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(GVRadius.control - 2),
                      onTap: () => setModal(() => selectedDay = day),
                      child: Center(
                        child: Text(
                          '$day',
                          style: GVTxt.sm(
                            c,
                            weight: FontWeight.w600,
                            color: isSelected ? c.ink : c.txt,
                            tabular: true,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: GVSpacing.md + 2),
              GVPillButton(
                label: 'Guardar ciclo',
                onPressed: () {
                  state.setCycleStartDay(selectedDay);
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// Displays an Apple-style bottom sheet to customize categories and accounts in the active space.
void showCustomizeSpaceSheet(BuildContext context, GoldVaultState state) {
  final c = GVColors.of(context);
  final catCtrl = TextEditingController();
  final acctCtrl = TextEditingController();
  final cardCtrl = TextEditingController();
  showGVSheet<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) => GVSheetContainer(
        title: 'Personalizar — ${state.curSpace.name}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'CICLO DEL MES',
              style: GVTxt.xs2(c, color: c.tertiary, weight: FontWeight.w700, letterSpacing: 0.7),
            ),
            const SizedBox(height: GVSpacing.xs + 2),
            GVListRow(
              surface: true,
              icon: Icons.calendar_today_outlined,
              title: state.usesCustomCycle
                  ? 'Día ${state.curSpace.cycleStartDay} (${cycleRangeLabel(state.cycleFrom, state.cycleTo)})'
                  : 'Mes calendario (día 1)',
              onTap: () {
                Navigator.pop(ctx);
                showCycleStartDaySheet(context, state);
              },
            ),
            const SizedBox(height: GVSpacing.md + 2),
            Text(
              'CATEGORÍAS',
              style: GVTxt.xs2(c, color: c.tertiary, weight: FontWeight.w700, letterSpacing: 0.7),
            ),
            const SizedBox(height: GVSpacing.xs + 2),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: state.curSpace.categories
                  .map(
                    (cat) => GVChip(
                      label: '${cat.icon} ${cat.name}',
                      variant: GVChipVariant.tag,
                      compact: true,
                      onDeleted: state.curSpace.categories.length > 1
                          ? () {
                              state.curSpace.categories.remove(cat);
                              state.pushSpace(state.curSpace);
                              setModal(() {});
                            }
                          : null,
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: GVSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: GVTextField(controller: catCtrl, hintText: 'Nueva categoría'),
                ),
                const SizedBox(width: 8),
                GVPillButton(
                  label: 'Añadir',
                  fullWidth: false,
                  compact: true,
                  onPressed: () {
                    if (catCtrl.text.trim().isEmpty) return;
                    state.curSpace.categories.add(
                      CategoryItem(name: catCtrl.text.trim(), icon: '🏷️'),
                    );
                    catCtrl.clear();
                    state.pushSpace(state.curSpace);
                    setModal(() {});
                  },
                ),
              ],
            ),
            const SizedBox(height: GVSpacing.md + 2),
            Text(
              'CUENTAS',
              style: GVTxt.xs2(c, color: c.tertiary, weight: FontWeight.w700, letterSpacing: 0.7),
            ),
            const SizedBox(height: GVSpacing.xs + 2),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: state.curSpace.accounts
                  .map(
                    (a) => GVChip(
                      label: a,
                      variant: GVChipVariant.tag,
                      compact: true,
                      onDeleted: state.curSpace.accounts.length > 1
                          ? () {
                              state.curSpace.accounts.remove(a);
                              state.pushSpace(state.curSpace);
                              setModal(() {});
                            }
                          : null,
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: GVSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: GVTextField(controller: acctCtrl, hintText: 'Nueva cuenta'),
                ),
                const SizedBox(width: 8),
                GVPillButton(
                  label: 'Añadir',
                  fullWidth: false,
                  compact: true,
                  onPressed: () {
                    if (acctCtrl.text.trim().isEmpty) return;
                    state.curSpace.accounts.add(acctCtrl.text.trim());
                    acctCtrl.clear();
                    state.pushSpace(state.curSpace);
                    setModal(() {});
                  },
                ),
              ],
            ),
            const SizedBox(height: GVSpacing.md + 2),
            Text(
              'TARJETAS DE CRÉDITO',
              style: GVTxt.xs2(c, color: c.tertiary, weight: FontWeight.w700, letterSpacing: 0.7),
            ),
            const SizedBox(height: GVSpacing.xs + 2),
            if (state.curSpace.creditCards.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Aún no has agregado tarjetas de crédito.',
                  style: GVTxt.xs(c, color: c.mut),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: state.curSpace.creditCards
                    .map(
                      (card) => GVChip(
                        label: card,
                        leadingIcon: Icons.credit_card_outlined,
                        variant: GVChipVariant.tag,
                        compact: true,
                        onDeleted: () {
                          state.curSpace.creditCards.remove(card);
                          state.pushSpace(state.curSpace);
                          setModal(() {});
                        },
                      ),
                    )
                    .toList(),
              ),
            const SizedBox(height: GVSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: GVTextField(
                    controller: cardCtrl,
                    hintText: 'Nueva tarjeta (ej: Nu Crédito, Visa)',
                  ),
                ),
                const SizedBox(width: 8),
                GVPillButton(
                  label: 'Añadir',
                  fullWidth: false,
                  compact: true,
                  onPressed: () {
                    final name = cardCtrl.text.trim();
                    if (name.isEmpty) return;
                    if (!state.curSpace.creditCards.any((e) => normText(e) == normText(name))) {
                      state.curSpace.creditCards.add(name);
                      state.pushSpace(state.curSpace);
                    }
                    cardCtrl.clear();
                    setModal(() {});
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  ).whenComplete(() {
    catCtrl.dispose();
    acctCtrl.dispose();
    cardCtrl.dispose();
  });
}

/// Displays an Apple-style bottom sheet for creating or editing a savings goal.
void showAddGoalSheet(BuildContext context, GoldVaultState state, {GoalItem? editing}) {
  final c = GVColors.of(context);
  final nameCtrl = TextEditingController(text: editing?.name ?? '');
  final targetCtrl = TextEditingController(
    text: editing != null && editing.target > 0 ? editing.target.toString() : '',
  );
  final savedCtrl = TextEditingController(
    text: editing?.savedOverride != null
        ? (editing!.savedOverride! % 1 == 0
              ? editing.savedOverride!.round().toString()
              : editing.savedOverride!.toStringAsFixed(2))
        : '',
  );
  String? linkedAccountId = editing?.linkedAccountId;
  final availableAccounts = state.spaceAccounts;

  showGVSheet<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => GVSheetContainer(
        title: editing == null ? 'Nueva meta de ahorro' : 'Editar meta',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GVTextField(controller: nameCtrl, hintText: 'Nombre (ej: Viaje, Moto, Fondo)'),
            const SizedBox(height: GVSpacing.sm),
            GVTextField(
              controller: targetCtrl,
              hintText: 'Monto objetivo en COP',
              keyboardType: TextInputType.number,
            ),
            if (availableAccounts.isNotEmpty) ...[
              const SizedBox(height: GVSpacing.s14),
              Text(
                'CUENTA O BOLSILLO VINCULADO (OPCIONAL)',
                style: GVTxt.xs2(c, color: c.tertiary, weight: FontWeight.w700, letterSpacing: 0.7),
              ),
              const SizedBox(height: GVSpacing.xs + 2),
              Wrap(
                spacing: GVSpacing.xs,
                runSpacing: GVSpacing.xs,
                children: [
                  GVChip(
                    label: 'Ninguna',
                    selected: linkedAccountId == null || linkedAccountId!.isEmpty,
                    compact: true,
                    onTap: () => setSheet(() => linkedAccountId = null),
                  ),
                  for (final acct in availableAccounts)
                    GVChip(
                      label: acct.name,
                      selected: linkedAccountId == acct.id || linkedAccountId == acct.name,
                      compact: true,
                      onTap: () => setSheet(() => linkedAccountId = acct.id),
                    ),
                ],
              ),
            ],
            if (linkedAccountId == null || linkedAccountId!.isEmpty) ...[
              const SizedBox(height: GVSpacing.s12),
              GVTextField(
                controller: savedCtrl,
                hintText: 'Ahorro manual en COP (opcional)',
                helperText: 'Déjalo vacío para calcular el avance con tus movimientos de ahorro.',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
            ],
            const SizedBox(height: GVSpacing.md + 2),
            GVPillButton(
              label: editing == null ? 'Guardar meta' : 'Guardar cambios',
              onPressed: () {
                final nm = nameCtrl.text.trim();
                final tg = int.tryParse(targetCtrl.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
                if (nm.isEmpty || tg <= 0) return;
                final cleanSaved = savedCtrl.text.trim().replaceAll(',', '.');
                final parsedSaved =
                    (linkedAccountId == null || linkedAccountId!.isEmpty) && cleanSaved.isNotEmpty
                    ? double.tryParse(cleanSaved)
                    : null;
                if (editing == null) {
                  final g = GoalItem(
                    id: genId('goal'),
                    name: nm,
                    target: tg,
                    savedOverride: parsedSaved != null && parsedSaved >= 0 ? parsedSaved : null,
                    linkedAccountId: linkedAccountId,
                  );
                  state.curSpace.goals.add(g);
                  state.pushGoal(g, state.curSpace.id);
                } else {
                  editing.name = nm;
                  editing.target = tg;
                  editing.linkedAccountId = linkedAccountId;
                  editing.savedOverride = parsedSaved != null && parsedSaved >= 0
                      ? parsedSaved
                      : null;
                  state.pushGoal(editing, state.curSpace.id);
                }
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    ),
  ).whenComplete(() {
    nameCtrl.dispose();
    targetCtrl.dispose();
    savedCtrl.dispose();
  });
}
