import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goldvault/models/models.dart';
import 'package:goldvault/services/cloud_adapter.dart';

void main() {
  group('Domain enums round-trip & wire parity with goldvault-api', () {
    test('MovementType wire values and predicates match backend contract', () {
      expect(MovementType.values.map((e) => e.wireValue).toSet(), {
        'expense',
        'income',
        'saving',
        'transfer',
        'adjustment',
        'card_payment',
        'loan_payment',
      });
      for (final value in MovementType.values) {
        expect(MovementType.fromWire(value.wireValue), value);
        expect(value.labelEs, isNotEmpty);
      }
      expect(MovementType.fromWire('unknown_type'), MovementType.expense);
      expect(MovementType.transfer.isSpecialized, isTrue);
      expect(MovementType.cardPayment.isDebtPayment, isTrue);
      expect(MovementType.loanPayment.isDebtPayment, isTrue);
      expect(MovementType.expense.isSpecialized, isFalse);
      expect(MovementType.transfer.reducesCarryover, isFalse);
      expect(MovementType.expense.reducesCarryover, isTrue);
    });

    test('MovementStatus wire values and helpers work safely', () {
      expect(MovementStatus.values.map((e) => e.wireValue).toSet(), {
        'paid',
        'pending',
        'planned',
        'cancelled',
      });
      for (final value in MovementStatus.values) {
        expect(MovementStatus.fromWire(value.wireValue), value);
      }
      expect(MovementStatus.fromWire(null), MovementStatus.paid);
      expect(MovementStatus.paid.isPaid, isTrue);
      expect(MovementStatus.pending.isOpenPending, isTrue);
      expect(MovementStatus.planned.isOpenPending, isTrue);
      expect(MovementStatus.cancelled.isActive, isFalse);
    });

    test('PaymentMethod, AccountType, CurrencyCode & ThemePreference round-trip', () {
      for (final value in PaymentMethod.values) {
        expect(PaymentMethod.fromWire(value.wireValue), value);
      }
      expect(AccountType.values.map((e) => e.wireValue).toSet(), {
        'bank',
        'savings',
        'pocket',
        'wallet',
        'cash',
      });
      for (final value in AccountType.values) {
        expect(AccountType.fromWire(value.wireValue), value);
      }
      expect(AccountType.pocket.supportsYield, isTrue);
      expect(AccountType.savings.supportsYield, isTrue);
      expect(AccountType.bank.supportsYield, isFalse);

      expect(AccountType.inferFromName('Bolsillo Vacaciones'), AccountType.pocket);
      expect(AccountType.inferFromName('Bóveda Impuestos'), AccountType.pocket);
      expect(AccountType.inferFromName('Cajita Nu'), AccountType.savings);
      expect(AccountType.inferFromName('Nequi'), AccountType.wallet);
      expect(AccountType.inferFromName('Efectivo'), AccountType.cash);
      expect(AccountType.inferFromName('Bancolombia'), AccountType.bank);

      expect(CurrencyCode.fromWire('usd'), CurrencyCode.usd);
      expect(CurrencyCode.fromWire('COP'), CurrencyCode.cop);
      expect(CurrencyCode.fromWire('EUR'), CurrencyCode.cop);

      expect(ThemePreference.auto.themeMode, ThemeMode.system);
      expect(ThemePreference.light.themeMode, ThemeMode.light);
      expect(ThemePreference.dark.themeMode, ThemeMode.dark);
    });

    test('MovementFilter matches types and statuses accurately', () {
      expect(
        MovementFilter.all.matchesTypeAndStatus(MovementType.expense, MovementStatus.paid),
        isTrue,
      );
      expect(
        MovementFilter.pending.matchesTypeAndStatus(MovementType.expense, MovementStatus.planned),
        isTrue,
      );
      expect(
        MovementFilter.pending.matchesTypeAndStatus(MovementType.expense, MovementStatus.paid),
        isFalse,
      );
      expect(
        MovementFilter.other.matchesTypeAndStatus(MovementType.cardPayment, MovementStatus.paid),
        isTrue,
      );
      expect(
        MovementFilter.other.matchesTypeAndStatus(MovementType.income, MovementStatus.paid),
        isFalse,
      );
      expect(
        MovementFilter.saving.matchesTypeAndStatus(MovementType.saving, MovementStatus.paid),
        isTrue,
      );
    });

    test('PendingSyncOp derives typed family and causal flush priority', () {
      const ops = [
        PendingSyncOp(kind: 'upsert_profile', entityId: 'p', payload: {}, queuedAt: '2026-12-20'),
        PendingSyncOp(kind: 'delete_goal', entityId: 'g1', payload: {}, queuedAt: '2026-12-20'),
        PendingSyncOp(kind: 'delete_movement', entityId: 'm1', payload: {}, queuedAt: '2026-12-20'),
        PendingSyncOp(kind: 'upsert_movement', entityId: 'm2', payload: {}, queuedAt: '2026-12-20'),
        PendingSyncOp(kind: 'upsert_goal', entityId: 'g2', payload: {}, queuedAt: '2026-12-20'),
        PendingSyncOp(kind: 'upsert_space', entityId: 's1', payload: {}, queuedAt: '2026-12-20'),
      ];
      final sorted = List<PendingSyncOp>.from(ops)
        ..sort((a, b) => a.flushPriority.compareTo(b.flushPriority));
      expect(sorted.map((o) => o.kindEnum).toList(), [
        PendingSyncKind.upsertSpace,
        PendingSyncKind.upsertGoal,
        PendingSyncKind.upsertMovement,
        PendingSyncKind.deleteMovement,
        PendingSyncKind.deleteGoal,
        PendingSyncKind.upsertProfile,
      ]);
      expect(sorted.first.familyEnum, SyncEntityFamily.space);
      expect(sorted.first.entityFamily, 'space');
    });

    test('Model typed getters align with serialized wire values', () {
      final mv = MovementModel.fromRow({
        'id': 'mv_1',
        'space_id': 'space_main',
        'date': '2026-12-20',
        'type': 'card_payment',
        'desc': 'Pago tarjeta',
        'amount': 120000,
        'account': 'Nu Bank',
        'payment_method': 'credit_card',
        'status': 'planned',
      });
      expect(mv.typeEnum, MovementType.cardPayment);
      expect(mv.statusEnum, MovementStatus.planned);
      expect(mv.paymentMethodEnum, PaymentMethod.creditCard);
      expect(mv.isSpecializedType, isTrue);

      final acct = AccountItem.fromJson({
        'id': 'acc_bolsillo',
        'space_id': 'space_main',
        'name': 'Bolsillo Emergencia',
        'type': 'pocket',
        'currency': 'USD',
        'balance': 1000,
        'annual_rate': 12.0,
      });
      expect(acct.typeEnum, AccountType.pocket);
      expect(acct.currencyEnum, CurrencyCode.usd);
      expect(acct.estimatedMonthlyYield, greaterThan(9.0));
    });

    test('No raw domain string comparisons remain in lib/', () {
      final rawDomainComparison = RegExp(
        r'''(==|!=)\s*['"](paid|pending|planned|cancelled|income|expense|saving|transfer|adjustment|card_payment|loan_payment|pocket|bank|savings|wallet|cash|account|credit_card|debit_card|USD|COP|EUR)['"]''',
      );
      final violations = <String>[];
      final libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue);

      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (line.trimLeft().startsWith('//')) continue;
          if (rawDomainComparison.hasMatch(line)) {
            violations.add('${entity.path}:${i + 1}: ${line.trim()}');
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Use Dart 3 enhanced domain enums from lib/models/enums.dart instead of raw string comparisons:\n'
            '${violations.join('\n')}',
      );
    });
  });

  group('Design system anti-drift guardrails', () {
    List<String> scanViolations(
      RegExp pattern, {
      bool allowTheme = false,
      bool allowDesignSystem = false,
    }) {
      final violations = <String>[];
      final libDir = Directory('lib');
      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final path = entity.path.replaceAll('\\', '/');
        if (allowTheme && path.startsWith('lib/theme/')) continue;
        if (allowDesignSystem && path.startsWith('lib/design_system/')) continue;
        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (line.trimLeft().startsWith('//')) continue;
          if (pattern.hasMatch(line)) {
            violations.add('$path:${i + 1}: ${line.trim()}');
          }
        }
      }
      return violations;
    }

    test('No raw Color(0x...) literals outside lib/theme/', () {
      expect(
        scanViolations(RegExp(r'Color\(0x'), allowTheme: true),
        isEmpty,
        reason:
            'Add semantic colors to GVColors in lib/theme/gold_theme.dart instead of hex literals.',
      );
    });

    test('No raw TextStyle( constructors outside lib/theme/', () {
      expect(
        scanViolations(RegExp(r'\bTextStyle\s*\('), allowTheme: true),
        isEmpty,
        reason: 'Use GVTxt.* typography tokens from lib/theme/gold_theme.dart.',
      );
    });

    test('No raw showModalBottomSheet or AlertDialog outside lib/design_system/', () {
      expect(
        scanViolations(RegExp(r'\bshowModalBottomSheet\s*\('), allowDesignSystem: true),
        isEmpty,
        reason: 'Use showGVSheet(...) from lib/design_system/.',
      );
      expect(
        scanViolations(RegExp(r'\bAlertDialog\s*\('), allowDesignSystem: true),
        isEmpty,
        reason: 'Use showGVConfirmDialog(...) or GVDialogFrame from lib/design_system/.',
      );
    });

    test('No raw ChoiceChip, Chip, TextField, or ScaffoldMessenger outside lib/design_system/', () {
      expect(
        scanViolations(RegExp(r'\b(ChoiceChip|Chip)\s*\('), allowDesignSystem: true),
        isEmpty,
        reason: 'Use GVChip from lib/design_system/.',
      );
      expect(
        scanViolations(RegExp(r'\bTextField\s*\('), allowDesignSystem: true),
        isEmpty,
        reason: 'Use GVTextField from lib/design_system/.',
      );
      expect(
        scanViolations(RegExp(r'\bScaffoldMessenger\b'), allowDesignSystem: true),
        isEmpty,
        reason: 'Use showGVToast(...) or captureGVToastHandle(...) from lib/design_system/.',
      );
    });

    test('No hardcoded numeric BorderRadius/Radius.circular outside theme & design_system', () {
      expect(
        scanViolations(
          RegExp(r'\b(BorderRadius|Radius)\.circular\(\s*[0-9]'),
          allowTheme: true,
          allowDesignSystem: true,
        ),
        isEmpty,
        reason: 'Use GVRadius.* tokens from lib/theme/gold_theme.dart.',
      );
    });
  });
}
