import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goldvault/design_system/design_system.dart';
import 'package:goldvault/models/models.dart';
import 'package:goldvault/screens/home_and_shells.dart';
import 'package:goldvault/state/app_state.dart';
import 'package:google_fonts/google_fonts.dart';

double _relativeLuminance(Color color) {
  double linearize(double channel) =>
      channel <= 0.03928 ? channel / 12.92 : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  final r = linearize(color.r);
  final g = linearize(color.g);
  final b = linearize(color.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double _contrastRatio(Color fg, Color bg) {
  final l1 = _relativeLuminance(fg);
  final l2 = _relativeLuminance(bg);
  final bright = math.max(l1, l2);
  final dark = math.min(l1, l2);
  return (bright + 0.05) / (dark + 0.05);
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('GVColors ThemeExtension & WCAG AA contrast', () {
    test('ThemeExtension is registered on both GoldTheme.light and GoldTheme.dark', () {
      expect(GoldTheme.light.extension<GVColors>(), isNotNull);
      expect(GoldTheme.dark.extension<GVColors>(), isNotNull);
    });

    test('copyWith and lerp interpolate tokens smoothly', () {
      final mid = GVColors.light.lerp(GVColors.dark, 0.5);
      expect(mid.isDark, isTrue);
      expect(mid.bg, isNot(equals(GVColors.light.bg)));
      expect(mid.bg, isNot(equals(GVColors.dark.bg)));

      final custom = GVColors.dark.copyWith(focusRing: Colors.amber);
      expect(custom.focusRing, Colors.amber);
      expect(custom.bg, GVColors.dark.bg);
    });

    test('Primary, muted, and tertiary text meet WCAG AA (>= 4.5:1) in light and dark modes', () {
      for (final (name, palette) in [('light', GVColors.light), ('dark', GVColors.dark)]) {
        for (final (surfaceName, bg) in [('bg', palette.bg), ('card', palette.card)]) {
          expect(
            _contrastRatio(palette.txt, bg),
            greaterThanOrEqualTo(4.5),
            reason: '$name txt on $surfaceName must meet WCAG AA',
          );
          expect(
            _contrastRatio(palette.mut, bg),
            greaterThanOrEqualTo(4.5),
            reason: '$name mut on $surfaceName must meet WCAG AA',
          );
          expect(
            _contrastRatio(palette.tertiary, bg),
            greaterThanOrEqualTo(4.5),
            reason: '$name tertiary on $surfaceName must meet WCAG AA',
          );
        }
      }
    });
  });

  group('Design system primitives', () {
    testWidgets('GVChip supports selection and tag deletion', (tester) async {
      var tapped = false;
      var deleted = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: GoldTheme.dark,
          home: Scaffold(
            body: Column(
              children: [
                GVChip(
                  label: 'Gastos',
                  selected: true,
                  variant: GVChipVariant.filter,
                  onTap: () => tapped = true,
                ),
                GVChip(
                  label: 'Mercado',
                  variant: GVChipVariant.tag,
                  onDeleted: () => deleted = true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('Gastos'));
      expect(tapped, isTrue);
      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(deleted, isTrue);
    });

    testWidgets('GVTextField v2 displays label, helper, and inline errorText', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: GoldTheme.light,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: GVTextField(
                label: 'Correo',
                hintText: 'tu@correo.com',
                errorText: 'Campo obligatorio',
              ),
            ),
          ),
        ),
      );
      expect(find.text('Correo'), findsOneWidget);
      expect(find.text('Campo obligatorio'), findsOneWidget);
    });

    testWidgets('showGVSheet and showGVConfirmDialog render uniformly', (tester) async {
      bool? confirmed;
      await tester.pumpWidget(
        MaterialApp(
          theme: GoldTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Column(
                children: [
                  GVPillButton(
                    label: 'Abrir hoja',
                    onPressed: () => showGVSheet<void>(
                      context: ctx,
                      builder: (_) =>
                          const GVSheetContainer(title: 'Prueba', child: Text('Contenido de hoja')),
                    ),
                  ),
                  GVPillButton(
                    label: 'Abrir diálogo',
                    onPressed: () async {
                      confirmed = await showGVConfirmDialog(
                        context: ctx,
                        title: '¿Confirmar?',
                        message: 'Acción irreversible.',
                        confirmLabel: 'Eliminar',
                        destructive: true,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir hoja'));
      await tester.pumpAndSettle();
      expect(find.text('Contenido de hoja'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Abrir diálogo'));
      await tester.pumpAndSettle();
      expect(find.text('¿Confirmar?'), findsOneWidget);
      await tester.tap(find.text('Eliminar'));
      await tester.pumpAndSettle();
      expect(confirmed, isTrue);
    });

    testWidgets('showGVToast, GVEmptyState, GVSkeleton, GVToggleRow render cleanly', (
      tester,
    ) async {
      var toggle = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: GoldTheme.dark,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (ctx, setState) => ListView(
                children: [
                  const GVEmptyState(
                    icon: Icons.inbox_outlined,
                    title: 'Sin datos',
                    subtitle: 'Agrega tu primer registro.',
                  ),
                  const GVSkeleton(rows: 2, rowHeight: 40),
                  GVToggleRow(
                    icon: Icons.notifications_none_rounded,
                    title: 'Alertas',
                    value: toggle,
                    onChanged: (v) => setState(() => toggle = v),
                  ),
                  GVPillButton(
                    label: 'Toast',
                    onPressed: () => showGVToast(ctx, 'Guardado', tone: GVToastTone.success),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text('Sin datos'), findsOneWidget);
      expect(find.byType(GVSkeletonBox), findsNWidgets(2));
      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(toggle, isTrue);
      await tester.tap(find.text('Toast'));
      await tester.pump();
      expect(find.text('Guardado'), findsOneWidget);
    });
  });

  group('Responsive & textScaler matrix (no RenderFlex overflow)', () {
    GoldVaultState seedState() {
      final st = GoldVaultState();
      st.accounts = [
        AccountItem(
          id: 'acc_1',
          spaceId: st.curSpace.id,
          name: 'Cajita cuota casa - 8 enero',
          type: 'pocket',
          currency: 'COP',
          balance: 1036514,
          annualRate: 11.5,
        ),
        AccountItem(
          id: 'acc_2',
          spaceId: st.curSpace.id,
          name: 'Cuenta Principal Internacional',
          type: 'bank',
          currency: 'USD',
          balance: 420.50,
          excluded: true,
          notes: 'Fondo de tercero',
        ),
      ];
      st.creditCards = [
        CreditCardItem(
          id: 'cc_1',
          spaceId: st.curSpace.id,
          name: 'Nu Crédito Platinum',
          currency: 'COP',
          limit: 5000000,
          currentBalance: 350000,
          statementBalance: 350000,
          minimumPayment: 50000,
          cutDay: 15,
          dueDay: 5,
          annualRate: 27.5,
        ),
      ];
      st.loans = [
        LoanItem(
          id: 'ln_1',
          spaceId: st.curSpace.id,
          name: 'Libre Inversion Nu',
          currency: 'COP',
          principal: 10884808,
          balance: 10884808,
          cuota: 1036514,
          termMonths: 12,
          paidCount: 0,
          annualRate: 28.5,
          paymentDay: 8,
        ),
      ];
      st.movements = [
        MovementModel(
          id: 'mv_1',
          space: st.curSpace.id,
          date: todayIso(),
          type: MovementType.expense.wireValue,
          desc: 'Mercado mensual grande con descripción larga',
          amount: 245000,
          category: 'Mercado',
          account: 'Nu Bank',
          status: MovementStatus.paid.wireValue,
        ),
        MovementModel(
          id: 'mv_2',
          space: st.curSpace.id,
          date: todayIso(),
          type: MovementType.income.wireValue,
          desc: 'Salario',
          amount: 4500000,
          source: 'Nómina',
          account: 'Nu Bank',
          status: MovementStatus.paid.wireValue,
        ),
      ];
      st.curSpace.goals = [GoalItem(id: 'g_1', name: 'Fondo de emergencia', target: 10000000)];
      return st;
    }

    for (final (label, size, scale, brightness) in [
      ('360x780 dark 1.3x', const Size(360, 780), 1.3, Brightness.dark),
      ('390x844 light 1.3x', const Size(390, 844), 1.3, Brightness.light),
      ('1280x800 dark 1.3x', const Size(1280, 800), 1.3, Brightness.dark),
      ('1280x800 light 1.0x', const Size(1280, 800), 1.0, Brightness.light),
    ]) {
      testWidgets('All 4 tabs render without overflow at $label', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final st = seedState();
        addTearDown(st.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: brightness == Brightness.dark ? GoldTheme.dark : GoldTheme.light,
            builder: (ctx, child) => MediaQuery(
              data: MediaQuery.of(ctx)
                  .copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
              child: child!,
            ),
            home: GoldVaultShell(state: st),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Home failed at $label');

        // Navigate through all 4 tabs and verify zero overflows.
        final movTab = size.width >= 920 ? 'Movimientos' : 'Movs';
        for (final tabName in [movTab, 'Metas', 'Ajustes', 'Inicio']) {
          await tester.tap(find.text(tabName).last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'Tab $tabName failed at $label');
        }
      });
    }
  });
}
