import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goldvault/main.dart';
import 'package:goldvault/models/models.dart';
import 'package:goldvault/screens/home_and_shells.dart';
import 'package:goldvault/services/analytics_service.dart';
import 'package:goldvault/state/app_state.dart';
import 'package:goldvault/theme/gold_theme.dart';
import 'package:goldvault/widgets/charts.dart';
import 'package:goldvault/widgets/gv_components.dart';
import 'package:goldvault/widgets/gv_motion.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });
  test('Only Android exposes notification listener controls', () {
    final state = GoldVaultState();
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      state.dispose();
    });
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(state.supportsBankNotifications, isFalse);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(state.supportsBankNotifications, isTrue);
  });

  testWidgets('Onboarding choices remain reachable on a short screen', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = GoldVaultState();
    addTearDown(state.dispose);
    await tester.pumpWidget(MaterialApp(home: OnboardingScreen(state: state)));
    await tester.ensureVisible(find.text('Desde cero'));
    expect(find.text('Configuración recomendada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('BankNotificationParser parses Nequi, Nu, Lulo, ARQ, Morse and ignores OTP', () {
    final sp = SpaceModel.fromTemplate('complete', first: true);
    for (final s in kBankSamples) {
      final res = BankNotificationParser.parse(
        rawText: s.text,
        rawTitle: s.title,
        rawApp: s.pkg,
        space: sp,
        fxRate: 4200,
      );
      expect(res.ok, isTrue, reason: 'Failed for ${s.bank}');
      expect(res.bank, equals(s.bank));
      expect(res.amount, greaterThan(0));
    }

    final otp = BankNotificationParser.parse(
      rawText: 'Tu clave dinámica de Nequi es 918273',
      rawTitle: 'Nequi',
      rawApp: 'com.nequi.MobileApp',
      space: sp,
      fxRate: 4200,
    );
    expect(otp.ok, isFalse);
    expect(otp.ignored, isTrue);
  });

  testWidgets(
    'GoldVaultApp renders StartupSplashScreen immediately and transitions to GoogleLoginScreen',
    (WidgetTester tester) async {
      final st = GoldVaultState();
      await tester.pumpWidget(GoldVaultApp(state: st));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      st.initialized = true;
      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
      st.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.text('Continuar con Google'), findsOneWidget);
      expect(find.byType(GoogleGIcon), findsOneWidget);
    },
  );

  testWidgets('GoldVaultShell renders Home, Movs, Metas, Ajustes and MovementSheet cleanly', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final st = GoldVaultState();
    await tester.pumpWidget(
      MaterialApp(
        theme: GoldTheme.build(Brightness.dark),
        home: GoldVaultShell(state: st),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Home view is visible and not crushed by bottomNavigationBar
    expect(find.text('Libre este mes'), findsOneWidget);
    final heroRect = tester.getRect(find.text('Libre este mes'));
    expect(heroRect.top, lessThan(200));

    // Switch to Movs
    await tester.tap(find.text('Movs'));
    await tester.pumpAndSettle();
    expect(find.text('Movimientos'), findsOneWidget);

    // Switch to Metas
    await tester.tap(find.text('Metas'));
    await tester.pumpAndSettle();
    expect(find.text('＋ Nueva meta'), findsOneWidget);

    // Switch to Ajustes
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Apariencia'), findsOneWidget);

    // Open MovementSheet (+)
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.text('CATEGORÍA'), findsOneWidget);
  });

  test('Cycle boundaries, debt installments and trends include only the right amounts', () {
    expect(cycleMonth(DateTime(2027, 1, 9), 10), '2026-12');
    expect(cycleMonth(DateTime(2027, 1, 10), 10), '2027-01');
    expect(cycleRangeForYm('2028-02', 10), ('2028-02-10', '2028-03-09'));
    final state = GoldVaultState()
      ..ym = '2026-12'
      ..fxRate = 4000;
    addTearDown(state.dispose);
    final space = SpaceModel.fromTemplate('complete', first: true)..cycleStartDay = 10;
    state.spaces[space.id] = space;
    state.loans = [
      LoanItem(
        id: 'loan',
        spaceId: space.id,
        name: 'Study',
        principal: 100,
        balance: 100,
        currency: 'USD',
        cuota: 25,
        nextDueDate: '2027-01-09',
        paidCount: 0,
      ),
    ];
    for (final (date, type, status) in [
      ('2026-12-09', 'expense', 'paid'),
      ('2026-12-10', 'income', 'paid'),
      ('2027-01-09', 'expense', 'paid'),
      ('2027-01-09', 'expense', 'planned'),
      ('2027-01-09', 'expense', 'pending'),
      ('2027-01-09', 'transfer', 'paid'),
      ('2027-01-09', 'card_payment', 'paid'),
      ('2027-01-10', 'expense', 'paid'),
    ]) {
      state.movements.add(
        MovementModel(
          id: genId('m'),
          space: space.id,
          date: date,
          type: type,
          status: status,
          desc: 'Test',
          amount: 100,
        ),
      );
    }
    final data = buildCycleTrend(state.movements, state.ym, 10);
    expect(data.last.inc, 100);
    expect(data.last.exp, 100);
    expect(data[4].exp, 100);
    expect(state.monthProjectedFreeCash, -100300);
  });

  test('Money entry recognizes grouped COP and decimal USD without changing signs', () {
    expect(parseLedgerAmount('25.000', 'COP'), 25000);
    expect(parseLedgerAmount('2.345.678', 'COP'), 2345678);
    expect(parseLedgerAmount('12,50', 'USD'), 12.5);
    expect(parseLedgerAmount('1,234.50', 'USD'), 1234.5);
    expect(parseLedgerAmount('12.50', 'COP'), isNull);
    expect(parseLedgerAmount('-45', 'COP'), isNull);
    expect(parseLedgerAmount('12..20', 'USD'), isNull);
  });

  for (final width in [360.0, 390.0, 1280.0]) {
    testWidgets('Large amounts and a long space name fit at $width pixels', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = GoldVaultState();
      addTearDown(state.dispose);
      final space = SpaceModel.fromTemplate(
        'complete',
        first: true,
        customName: 'A very long personal space name spanning the whole screen',
      )..cycleStartDay = 10;
      state.spaces[space.id] = space;
      state.movements = List.generate(
        200,
        (i) => MovementModel(
          id: 'm$i',
          space: space.id,
          date: todayIso(),
          type: i == 0 ? 'income' : 'expense',
          status: i == 1 ? 'pending' : 'paid',
          desc: 'Lunch $i',
          amount: 99999999999,
          category: 'Dining',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: width == 390 ? GoldTheme.dark : GoldTheme.light,
          home: GoldVaultShell(state: state),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(formatMoney(state.monthProjectedFreeCash)), findsOneWidget);
      await tester.tap(find.byTooltip('Ver cálculo'));
      await tester.pumpAndSettle();
      expect(find.text('Cómo se calcula'), findsOneWidget);
      expect(find.text('Pagos de deuda'), findsOneWidget);
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
      if (width >= 920) {
        expect(find.byType(GVGlassDock), findsNothing);
        expect(find.text('Nuevo movimiento'), findsOneWidget);
      }
      await tester.tap(find.text(width >= 920 ? 'Movimientos' : 'Movs'));
      await tester.pumpAndSettle();
      expect(find.byType(GVMovementRow).evaluate().length, lessThan(30));
      await tester.enterText(find.byType(TextField), 'Lunch 199');
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(GVMovementRow), matching: find.text('Lunch 199')),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Limpiar búsqueda'));
      await tester.pumpAndSettle();
      expect(state.movQuery, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Disabled spring controls ignore taps and reduced motion shows final values', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: GVSpringTap(
              enabled: false,
              onTap: () => taps++,
              child: const GVAnimatedMoney(amount: 5200, style: TextStyle()),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text(formatMoney(5200)));
    expect(taps, 0);
  });

  testWidgets('Editing USD preserves its historical conversion on a description-only change', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = GoldVaultState()..fxRate = 4900;
    addTearDown(state.dispose);
    final sp = SpaceModel.fromTemplate('complete', first: true);
    state.spaces[sp.id] = sp;
    final original = MovementModel(
      id: 'usd',
      space: sp.id,
      date: todayIso(),
      type: 'expense',
      desc: 'Dinner',
      amount: 50000,
      account: 'Nequi',
      fx: const FxInfo(ccy: 'USD', amount: 12.5, rate: 4000),
    );
    state.movements.add(original);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MovementSheet(state: state, editing: original),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('12.50'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Dinner at home');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Guardar movimiento'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar movimiento'));
    await tester.pumpAndSettle();
    expect(state.movements.single.desc, 'Dinner at home');
    expect(state.movements.single.amount, 50000);
    expect(state.movements.single.fx!.rate, 4000);
  });

  testWidgets('Home hero KPIs drill down into filtered Movs and clear stale search query', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final st = GoldVaultState()..movQuery = 'stale search';
    addTearDown(st.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: GoldTheme.build(Brightness.dark),
        home: GoldVaultShell(state: st),
      ),
    );
    await tester.pumpAndSettle();

    // Tap "Gastos" in Home hero -> opens Movs filtered to expense
    await tester.tap(find.text('Gastos').first);
    await tester.pumpAndSettle();
    expect(find.text('Movimientos'), findsOneWidget);
    expect(st.movFilter, MovementFilter.expense.wireValue);
    expect(st.movQuery, isEmpty);

    // Return to Inicio and tap "Ingresos"
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ingresos').first);
    await tester.pumpAndSettle();
    expect(find.text('Movimientos'), findsOneWidget);
    expect(st.movFilter, MovementFilter.income.wireValue);

    // Return to Inicio and tap "Ahorro"
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ahorro').first);
    await tester.pumpAndSettle();
    expect(find.text('Movimientos'), findsOneWidget);
    expect(st.movFilter, MovementFilter.saving.wireValue);
  });

  testWidgets('Cycle start day can be configured from Home breakdown sheet and Settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final st = GoldVaultState();
    final sp = SpaceModel.fromTemplate('complete', first: true);
    st.spaces[sp.id] = sp;
    addTearDown(st.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: GoldTheme.build(Brightness.dark),
        home: GoldVaultShell(state: st),
      ),
    );
    await tester.pumpAndSettle();

    // Open breakdown sheet from Home hero and tap "Cambiar ciclo"
    await tester.tap(find.text('Libre este mes'));
    await tester.pumpAndSettle();
    expect(find.text('Cambiar ciclo'), findsOneWidget);
    await tester.tap(find.text('Cambiar ciclo'));
    await tester.pumpAndSettle();

    // Pick day 10 and save
    await tester.tap(find.text('10').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar ciclo'));
    await tester.pumpAndSettle();

    expect(st.curSpace.cycleStartDay, 10);
    expect(st.usesCustomCycle, isTrue);

    // Verify Settings displays the configured cycle and allows resetting to day 1
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Ciclo del mes'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ciclo del mes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar ciclo'));
    await tester.pumpAndSettle();

    expect(st.curSpace.cycleStartDay, 1);
    expect(st.usesCustomCycle, isFalse);
  });

  testWidgets('3-step Onboarding configures cycle start day and creates space', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final st = GoldVaultState();
    addTearDown(st.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: GoldTheme.build(Brightness.dark),
        home: OnboardingScreen(state: st),
      ),
    );
    await tester.pumpAndSettle();

    // Step 1 -> choose template
    await tester.tap(find.text('Configuración recomendada'));
    await tester.pumpAndSettle();
    expect(find.text('¿Qué día inicia tu ciclo?'), findsOneWidget);

    // Step 2 -> choose day 10
    await tester.tap(find.text('Día 10'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Step 3 -> confirm
    expect(find.text('Tu bóveda está lista'), findsOneWidget);
    await tester.tap(find.text('Empezar'));
    await tester.pumpAndSettle();

    expect(st.spaces.length, 1);
    expect(st.curSpace.cycleStartDay, 10);
  });

  test('AnalyticsService is a safe no-op without POSTHOG_API_KEY', () {
    final svc = AnalyticsService(apiKey: '');
    expect(svc.isEnabled, isFalse);
    svc.identify('user_123');
    expect(svc.distinctId, 'user_123');
    svc.track(AnalyticsEvent.appOpened);
    svc.captureError(StateError('boom'), StackTrace.current, screen: 'home');
    svc.reset();
    expect(svc.distinctId, startsWith('anon_'));
  });

  testWidgets('Settings feedback button opens sheet and validates short messages inline', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final st = GoldVaultState();
    addTearDown(st.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: GoldTheme.build(Brightness.dark),
        home: GoldVaultShell(state: st),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Enviar comentarios'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Enviar comentarios'));
    await tester.pumpAndSettle();
    expect(find.text('Enviar'), findsOneWidget);

    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe al menos 3 caracteres.'), findsOneWidget);
  });

  test(
    'Excluded accounts are omitted from liquid/savings totals and goals support manual/linked',
    () {
      final st = GoldVaultState();
      final sp = SpaceModel.fromTemplate('complete', first: true);
      st.spaces[sp.id] = sp;
      st.accounts = [
        AccountItem(
          id: 'acc_nu',
          spaceId: sp.id,
          name: 'Nu Bank',
          type: 'bank',
          currency: 'COP',
          balance: 1000000,
        ),
        AccountItem(
          id: 'acc_viena',
          spaceId: sp.id,
          name: 'Cajita Viena',
          type: 'savings',
          currency: 'COP',
          balance: 510000,
          excluded: true,
          notes: 'Plata de Viena',
        ),
      ];
      expect(st.totalLiquidBalanceCop, 1000000);
      expect(st.savingsBalanceCop, 0);

      sp.goals = [
        GoalItem(id: 'g_manual', name: 'Viaje', target: 1000000, savedOverride: 500000),
        GoalItem(id: 'g_linked', name: 'Viena', target: 510000, linkedAccountId: 'acc_viena'),
      ];
      expect(st.goalSaved('g_manual'), 500000);
      expect(st.goalSaved('g_linked'), 510000);
    },
  );

  test(
    'realAvailableCop deducts savings, in-cycle pendings, uncovered loans, and credit cards',
    () {
      final st = GoldVaultState()
        ..ym = '2026-12'
        ..fxRate = 4000;
      final sp = SpaceModel.fromTemplate('complete', first: true)..cycleStartDay = 10;
      st.spaces[sp.id] = sp;
      st.accounts = [
        AccountItem(
          id: 'acc_nu',
          spaceId: sp.id,
          name: 'Nu Bank',
          type: 'bank',
          currency: 'COP',
          balance: 2000000,
        ),
        AccountItem(
          id: 'acc_save',
          spaceId: sp.id,
          name: 'Cajita',
          type: 'savings',
          currency: 'COP',
          balance: 500000,
        ),
      ];
      st.creditCards = [
        CreditCardItem(
          id: 'cc_rappi',
          spaceId: sp.id,
          name: 'RappiCard',
          limit: 1000000,
          statementBalance: 150000,
          currentBalance: 150000,
          minimumPayment: 50000,
          currency: 'COP',
        ),
      ];
      st.loans = [
        LoanItem(
          id: 'ln_nu',
          spaceId: sp.id,
          name: 'Libre Inversion',
          principal: 10000000,
          balance: 10000000,
          currency: 'COP',
          cuota: 500000,
          nextDueDate: '2027-01-08',
          paidCount: 0,
        ),
      ];
      st.movements = [
        MovementModel(
          id: 'p_in',
          space: sp.id,
          date: '2026-12-28',
          type: 'expense',
          desc: 'Smart Fit',
          amount: 100000,
          account: 'Nu Bank',
          status: 'pending',
        ),
        MovementModel(
          id: 'p_out',
          space: sp.id,
          date: '2027-01-14',
          type: 'expense',
          desc: 'Internet',
          amount: 100000,
          account: 'Nu Bank',
          status: 'pending',
        ),
      ];
      // Upcoming pending (after cycle end) never moves the headline.
      expect(st.realAvailableCop, 1250000);
      expect(st.heroPrimaryAmount, 1250000);

      // A pocket that backs the loan covers the installment instead of deducting it twice.
      st.accounts = [
        st.accounts.first,
        AccountItem(
          id: 'acc_save',
          spaceId: sp.id,
          name: 'Cajita',
          type: 'savings',
          currency: 'COP',
          balance: 500000,
          earmarkedLoanId: 'ln_nu',
        ),
      ];
      expect(st.savingsEarmarkedForLoansCop, 500000);
      expect(st.uncoveredLoanPaymentsTotal, 0);
      expect(st.realAvailableCop, 1750000);

      // Name-based "cuota" pocket fallback also prevents double deduction without earmarkedLoanId.
      st.accounts = [
        st.accounts.first,
        AccountItem(
          id: 'acc_cuota_named',
          spaceId: sp.id,
          name: 'Cajita cuota casa - 8 enero',
          type: 'savings',
          currency: 'COP',
          balance: 500000,
        ),
      ];
      expect(st.savingsEarmarkedForLoansCop, 500000);
      expect(st.uncoveredLoanPaymentsTotal, 0);
      expect(st.realAvailableCop, 1750000);

      // Paid saving with destination pocket keeps totalLiquidBalanceCop equal and raises savings.
      final beforeLiquid = st.totalLiquidBalanceCop;
      final beforeSavings = st.savingsBalanceCop;
      st.saveMovement(
        MovementModel(
          id: 'mv_sav_dest',
          space: sp.id,
          date: '2026-12-27',
          type: 'saving',
          desc: 'Ahorro cajita',
          amount: 200000,
          account: 'Nu Bank',
          source: 'Cajita cuota casa - 8 enero',
          status: 'paid',
        ),
      );
      expect(st.totalLiquidBalanceCop, beforeLiquid);
      expect(st.savingsBalanceCop, beforeSavings + 200000);
    },
  );
}
