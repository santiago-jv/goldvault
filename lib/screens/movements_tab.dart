import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/gold_theme.dart';
import '../widgets/gv_components.dart';
import '../widgets/gv_motion.dart';

class MovementsTab extends StatefulWidget {
  final GoldVaultState state;
  final void Function({MovementModel? editing, MovementModel? prefilled}) onOpenSheet;

  const MovementsTab({super.key, required this.state, required this.onOpenSheet});

  @override
  State<MovementsTab> createState() => _MovementsTabState();
}

class _MovementsTabState extends State<MovementsTab> {
  GoldVaultState get state => widget.state;
  late final _search = TextEditingController(text: state.movQuery);
  List<MovementModel>? _source;
  List<MovementModel> _sorted = [];
  final _searchIndex = <String, String>{};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = GVColors.of(context);
    final source = state.monthMovements;
    if (!identical(source, _source)) {
      _source = source;
      _sorted = source.toList()..sort((a, b) => b.date.compareTo(a.date));
      _searchIndex.clear();
    }
    var list = _sorted;
    if (state.movFilter != 'all') {
      list = list.where((x) {
        if (state.movFilter == 'pending') {
          return x.status == 'pending' || x.status == 'planned';
        }
        if (state.movFilter == 'other') {
          return x.isSpecializedType;
        }
        return x.type == state.movFilter;
      }).toList();
    }
    if (state.movQuery.trim().isNotEmpty) {
      final nq = normText(state.movQuery);
      list = list.where((x) {
        final hay = _searchIndex.putIfAbsent(
          x.id,
          () => normText('${x.desc} ${x.category ?? ''} ${x.account ?? ''} ${x.amount}'),
        );
        return hay.contains(nq);
      }).toList();
    }

    const filters = [
      ('all', 'Todos'),
      ('expense', 'Gastos'),
      ('saving', 'Ahorros'),
      ('income', 'Ingresos'),
      ('pending', 'Pendientes'),
      ('other', 'Pagos / Transf.'),
    ];

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Movimientos', style: GVTxt.h1(c)),
                  if (state.usesCustomCycle)
                    Text(
                      'Ciclo ${cycleRangeLabel(state.cycleFrom, state.cycleTo)}',
                      style: GVTxt.xs(c, color: c.mut),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GVMonthStepper(ym: state.ym, onShift: state.shiftMonth),
          ],
        ),
        const SizedBox(height: 14),
        GVTextField(
          controller: _search,
          suffixIcon: state.movQuery.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Limpiar búsqueda',
                  onPressed: () {
                    _search.clear();
                    state.setMovQuery('');
                  },
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
          hintText: 'Buscar descripción, categoría, cuenta…',
          prefixIcon: Icons.search_rounded,
          onChanged: state.setMovQuery,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: filters.map((f) {
            final on = state.movFilter == f.$1;
            return GVSpringTap(
              onTap: () => state.setMovFilter(f.$1),
              pressedScale: 0.95,
              haptic: true,
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : GVMotion.fast,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: on ? c.acc : c.card,
                  borderRadius: BorderRadius.circular(GVRadius.pill),
                  border: Border.all(color: on ? c.acc : c.line),
                ),
                child: Text(
                  f.$2,
                  style: GVTxt.xs(
                    c,
                    weight: on ? FontWeight.w700 : FontWeight.w500,
                    color: on ? c.ink : c.txt,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          GVCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
            child: Column(
              children: [
                Icon(Icons.receipt_long_rounded, size: 32, color: c.tertiary),
                const SizedBox(height: 10),
                Text(
                  state.movQuery.isNotEmpty
                      ? 'Nada coincide con tu búsqueda.'
                      : 'Sin movimientos en este periodo.',
                  style: GVTxt.sm(c),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
      ],
    );
    return ListView.builder(
      key: PageStorageKey('movements-${state.curSpace.id}-${state.ym}'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
      itemCount: list.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) return header;
        final i = index - 1;
        final movement = list[i];
        final first = i == 0 || list[i - 1].date != movement.date;
        final last = i == list.length - 1 || list[i + 1].date != movement.date;
        const corner = Radius.circular(GVRadius.bento);
        return Column(
          key: ValueKey(movement.id),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (first)
              Padding(
                padding: const EdgeInsets.only(left: 6, bottom: 8),
                child: Text(
                  shortDateEs(movement.date).toUpperCase(),
                  style: GVTxt.xs2(
                    c,
                    color: c.tertiary,
                    weight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            Material(
              color: c.card,
              borderRadius: BorderRadius.vertical(
                top: first ? corner : Radius.zero,
                bottom: last ? corner : Radius.zero,
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: EdgeInsets.fromLTRB(14, first ? 6 : 0, 14, last ? 6 : 0),
                child: GVMovementRow(
                  state: state,
                  movement: movement,
                  onTap: () => widget.onOpenSheet(editing: movement),
                  showDivider: !last,
                ),
              ),
            ),
            if (last) const SizedBox(height: 16),
          ],
        );
      },
    );
  }
}
