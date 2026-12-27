import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goldvault/models/models.dart';
import 'package:goldvault/screens/home_tab.dart';
import 'package:goldvault/screens/movement_sheet.dart';
import 'package:goldvault/state/app_state.dart';
import 'package:goldvault/theme/gold_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Session _fakeSession(String userId) => Session(
  accessToken: 'fake-token-$userId',
  tokenType: 'bearer',
  user: User(
    id: userId,
    appMetadata: const {},
    userMetadata: const {},
    aud: 'authenticated',
    createdAt: '2026-12-01T00:00:00Z',
  ),
);

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('AccountItem supports pocket type, annualRate, and estimatedMonthlyYield', () {
    final pocket = AccountItem.fromJson({
      'id': 'acc_bolsillo_viaje',
      'space_id': 'space_main',
      'name': 'Bolsillo Viaje',
      'type': 'pocket',
      'currency': 'COP',
      'balance': 1200000,
      'annual_rate': 11.5,
    });
    expect(pocket.type, 'pocket');
    expect(pocket.annualRate, 11.5);
    expect(pocket.estimatedMonthlyYield, greaterThan(10000));
    expect(pocket.toJson()['annual_rate'], 11.5);
  });

  test('State getters match API summary for savings and pockets', () {
    final st = GoldVaultState()..fxRate = 4000;
    addTearDown(st.dispose);
    final sp = SpaceModel.fromTemplate('complete', first: true);
    st.spaces[sp.id] = sp;
    st.accounts = [
      AccountItem(
        id: 'acc_bank',
        spaceId: sp.id,
        name: 'Nu Bank',
        type: 'bank',
        currency: 'COP',
        balance: 200000,
      ),
      AccountItem(
        id: 'acc_sav',
        spaceId: sp.id,
        name: 'Cajita',
        type: 'savings',
        currency: 'COP',
        balance: 500000,
      ),
      AccountItem(
        id: 'acc_pocket_cop',
        spaceId: sp.id,
        name: 'Bolsillo Emergencia',
        type: 'pocket',
        currency: 'COP',
        balance: 1000000,
        annualRate: 12.0,
      ),
      AccountItem(
        id: 'acc_pocket_usd',
        spaceId: sp.id,
        name: 'USD Pocket',
        type: 'pocket',
        currency: 'USD',
        balance: 100,
        annualRate: 4.5,
      ),
    ];
    expect(st.pocketsBalanceCop, 1400000);
    expect(st.savingsBalanceCop, 1900000);
    expect(st.totalLiquidBalanceCop, 2100000);
  });

  test('Multi-user session switch isolates cached data and scoped webhook tokens', () async {
    SharedPreferences.setMockInitialValues({});
    final st = GoldVaultState();
    addTearDown(st.dispose);
    await st.init();

    st.session = _fakeSession('user_a');
    final tokenA = st.webhookToken;
    expect(tokenA, isNotEmpty);
    st.accounts = [
      const AccountItem(
        id: 'acc_a',
        spaceId: 'space_main',
        name: 'Secret A',
        type: 'pocket',
        currency: 'COP',
        balance: 500000,
      ),
    ];

    st.session = _fakeSession('user_b');
    expect(st.accounts, isEmpty);
    expect(st.webhookToken, isNotEmpty);
    expect(st.webhookToken, isNot(equals(tokenA)));

    st.session = null;
    expect(st.webhookToken, isEmpty);
    expect(st.accounts, isEmpty);
  });

  testWidgets(
    'MovementSheet blocks saving an expense without origin and accepts pocket selection',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final st = GoldVaultState();
      addTearDown(st.dispose);
      final sp = SpaceModel.fromTemplate('complete', first: true);
      st.spaces[sp.id] = sp;
      st.accounts = [
        AccountItem(
          id: 'acc_pocket',
          spaceId: sp.id,
          name: 'Bolsillo Viaje',
          type: 'pocket',
          currency: 'COP',
          balance: 400000,
          annualRate: 11.5,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: GoldTheme.dark,
          home: Scaffold(body: MovementSheet(state: st)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('¿DE DÓNDE SALIÓ EL DINERO?'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '25000');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Guardar movimiento'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar movimiento'));
      await tester.pumpAndSettle();

      expect(
        find.text('Selecciona de qué cuenta, bolsillo o tarjeta salió el dinero.'),
        findsOneWidget,
      );
      expect(st.movements, isEmpty);

      await tester.scrollUntilVisible(
        find.text('Bolsillo Viaje'),
        -150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bolsillo Viaje'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Guardar movimiento'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar movimiento'));
      await tester.pumpAndSettle();

      expect(st.movements, hasLength(1));
      expect(st.movements.single.account, 'Bolsillo Viaje');
    },
  );

  for (final width in [360.0, 1280.0]) {
    testWidgets('HomeTab renders pocket accounts with % E.A. without overflow at ${width}px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final st = GoldVaultState();
      addTearDown(st.dispose);
      final sp = SpaceModel.fromTemplate('complete', first: true);
      st.spaces[sp.id] = sp;
      st.accounts = [
        AccountItem(
          id: 'acc_pocket',
          spaceId: sp.id,
          name: 'Bolsillo Emergencia',
          type: 'pocket',
          currency: 'COP',
          balance: 1500000,
          annualRate: 11.5,
        ),
        AccountItem(
          id: 'acc_bank',
          spaceId: sp.id,
          name: 'Nu Bank',
          type: 'bank',
          currency: 'COP',
          balance: 250000,
        ),
      ];

      final ctrl = TextEditingController();
      addTearDown(ctrl.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: GoldTheme.dark,
          home: Scaffold(
            body: HomeTab(
              state: st,
              quickController: ctrl,
              onSubmitQuickEntry: () {},
              onOpenSheet: ({editing, prefilled}) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cuentas'));
      await tester.pumpAndSettle();

      expect(find.text('Bolsillo Emergencia'), findsOneWidget);
      expect(find.textContaining('11,5% E.A.'), findsOneWidget);
      expect(find.text('+ Crear'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [360.0, 1280.0]) {
    testWidgets(
      'HomeTab renders full credit card and loan metadata without overflow at ${width}px',
      (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final st = GoldVaultState();
        addTearDown(st.dispose);
        final sp = SpaceModel.fromTemplate('complete', first: true);
        st.spaces[sp.id] = sp;
        st.creditCards = [
          CreditCardItem(
            id: 'cc_nu',
            spaceId: sp.id,
            name: 'Nu Crédito',
            limit: 4500000,
            statementBalance: 300000,
            currentBalance: 450000,
            cutDay: 15,
            dueDay: 28,
            minimumPayment: 180000,
            annualRate: 27.5,
            currency: 'COP',
          ),
        ];
        st.loans = [
          LoanItem(
            id: 'loan_nu',
            spaceId: sp.id,
            name: 'Libre inversión Nu',
            principal: 10884808,
            balance: 9800000,
            currency: 'COP',
            annualRate: 28.5,
            termMonths: 12,
            cuota: 1036514,
            firstDueDate: '2027-01-08',
            nextDueDate: '2027-01-08',
            paymentDay: 8,
            account: 'Nu Bank',
            paidCount: 1,
          ),
        ];

        final ctrl = TextEditingController();
        addTearDown(ctrl.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: GoldTheme.dark,
            home: Scaffold(
              body: HomeTab(
                state: st,
                quickController: ctrl,
                onSubmitQuickEntry: () {},
                onOpenSheet: ({editing, prefilled}) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Cuentas'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Cupo'), findsOneWidget);
        expect(find.textContaining('Corte día 15'), findsOneWidget);
        expect(find.textContaining('Pago día 28'), findsOneWidget);
        expect(find.textContaining('Mín.'), findsOneWidget);
        expect(find.textContaining('Tasa 27.5% E.A.'), findsOneWidget);
        expect(find.textContaining('1/12 cuotas'), findsOneWidget);
        expect(find.textContaining('Tasa 28.5% E.A.'), findsOneWidget);
        expect(find.textContaining('Nu Bank'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  }

  test('GoalItem.fromJson keeps savedOverride null when tracking_mode is movements', () {
    final g = GoalItem.fromJson({
      'id': 'g1',
      'name': 'Moto',
      'target': 5000000,
      'saved': 0,
      'saved_override': null,
      'tracking_mode': 'movements',
    });
    expect(g.savedOverride, isNull);
    final roundTrip = GoalItem.fromJson(g.toJson());
    expect(roundTrip.savedOverride, isNull);

    final st = GoldVaultState();
    addTearDown(st.dispose);
    final sp = SpaceModel.fromTemplate('complete', first: true)..goals = [g];
    st.spaces[sp.id] = sp;
    st.movements = [
      MovementModel(
        id: 'mv_sav_1',
        space: sp.id,
        date: todayIso(),
        type: 'saving',
        desc: 'Abono moto',
        amount: 350000,
        account: 'Nu Bank',
        goalId: 'g1',
        status: 'paid',
      ),
    ];
    expect(st.goalSaved('g1'), 350000);
  });

  test('Historical cycle stepping switches hero from live available to cycle flow', () {
    final st = GoldVaultState()..fxRate = 4000;
    addTearDown(st.dispose);
    final sp = SpaceModel.fromTemplate('complete', first: true);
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
    ];
    expect(st.isCurrentCycle, isTrue);
    expect(st.showRealAvailableHero, isTrue);
    expect(st.heroPrimaryAmount, 2000000);

    st.shiftMonth(-1);
    expect(st.isCurrentCycle, isFalse);
    expect(st.showRealAvailableHero, isFalse);
    expect(st.heroPrimaryAmount, st.monthProjectedFreeCash);
  });

  testWidgets('Signed centavo adjustments and excluded accounts render cleanly at 360px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final adj = MovementModel.fromRow({
      'id': 'mv_adj_cent',
      'space_id': 'space_main',
      'date': todayIso(),
      'type': 'adjustment',
      'desc': 'Ajuste exacto',
      'amount': 1250.5,
      'signed_amount': -1250.5,
      'account': 'Nu Bank',
      'status': 'paid',
    });
    expect(formatAdjustmentAmount(adj), '−\$1.250,50');

    final st = GoldVaultState()..fxRate = 4000;
    addTearDown(st.dispose);
    final sp = SpaceModel.fromTemplate('complete', first: true);
    st.spaces[sp.id] = sp;
    st.movements = [adj];
    st.accounts = [
      AccountItem(
        id: 'acc_third_party',
        spaceId: sp.id,
        name: 'Dinero de terceros muy largo',
        type: 'bank',
        currency: 'COP',
        balance: 500000,
        excluded: true,
        notes: 'Fondos en custodia temporal',
      ),
    ];
    final ctrl = TextEditingController();
    addTearDown(ctrl.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: GoldTheme.dark,
        home: Scaffold(
          body: HomeTab(
            state: st,
            quickController: ctrl,
            onSubmitQuickEntry: () {},
            onOpenSheet: ({editing, prefilled}) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('−\$1.250,50'), findsOneWidget);

    await tester.tap(find.text('Cuentas'));
    await tester.pumpAndSettle();
    expect(find.text('Excluida'), findsOneWidget);
    expect(find.text('Fondos en custodia temporal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
