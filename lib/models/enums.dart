import 'package:flutter/material.dart';

/// Canonical domain enums for GoldVault Flutter client.
/// All wire values match `goldvault-api/app/domain/enums.py` 1-to-1.
/// User-facing Spanish labels (`labelEs`) live here as the single source of truth.

enum MovementType {
  expense('expense', 'Gasto'),
  income('income', 'Ingreso'),
  saving('saving', 'Ahorro'),
  transfer('transfer', 'Transferencia'),
  adjustment('adjustment', 'Ajuste'),
  cardPayment('card_payment', 'Pago tarjeta'),
  loanPayment('loan_payment', 'Pago préstamo');

  final String wireValue;
  final String labelEs;

  const MovementType(this.wireValue, this.labelEs);

  bool get isSpecialized =>
      this == transfer || this == adjustment || this == cardPayment || this == loanPayment;

  bool get isDebtPayment => this == cardPayment || this == loanPayment;

  bool get reducesCarryover =>
      this == expense || this == saving || this == cardPayment || this == loanPayment;

  static MovementType fromWire(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final value in MovementType.values) {
      if (value.wireValue == normalized) return value;
    }
    return MovementType.expense;
  }
}

enum MovementStatus {
  paid('paid', 'Pagado'),
  pending('pending', 'Pendiente'),
  planned('planned', 'Planeado'),
  cancelled('cancelled', 'Cancelado');

  final String wireValue;
  final String labelEs;

  const MovementStatus(this.wireValue, this.labelEs);

  bool get isPaid => this == paid;
  bool get isOpenPending => this == pending || this == planned;
  bool get isActive => this != cancelled;

  static MovementStatus fromWire(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final value in MovementStatus.values) {
      if (value.wireValue == normalized) return value;
    }
    return MovementStatus.paid;
  }
}

enum PaymentMethod {
  account('account', 'Cuenta / Efectivo'),
  creditCard('credit_card', 'Tarjeta de crédito');

  final String wireValue;
  final String labelEs;

  const PaymentMethod(this.wireValue, this.labelEs);

  static PaymentMethod fromWire(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final value in PaymentMethod.values) {
      if (value.wireValue == normalized) return value;
    }
    return PaymentMethod.account;
  }
}

enum AccountType {
  bank('bank', 'Banco'),
  savings('savings', 'Ahorro'),
  pocket('pocket', 'Bolsillo'),
  wallet('wallet', 'Billetera'),
  cash('cash', 'Efectivo');

  final String wireValue;
  final String labelEs;

  const AccountType(this.wireValue, this.labelEs);

  bool get isSavingsLike => this == savings || this == pocket;
  bool get supportsYield => this == savings || this == pocket;

  static AccountType fromWire(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final value in AccountType.values) {
      if (value.wireValue == normalized) return value;
    }
    return AccountType.bank;
  }

  /// Infers a sensible default account type from its Spanish/English display name.
  static AccountType inferFromName(String name) {
    final lower = name.trim().toLowerCase();
    if (lower.contains('bolsillo') || lower.contains('boveda') || lower.contains('bóveda')) {
      return AccountType.pocket;
    }
    if (lower.contains('cajita') || lower.contains('ahorro')) return AccountType.savings;
    if (lower.contains('efectivo') || lower.contains('cash')) return AccountType.cash;
    if (lower.contains('nequi') ||
        lower.contains('daviplata') ||
        lower.contains('dale') ||
        lower.contains('wallet')) {
      return AccountType.wallet;
    }
    return AccountType.bank;
  }
}

enum CurrencyCode {
  cop('COP', '\$'),
  usd('USD', 'US\$');

  final String wireValue;
  final String symbol;

  const CurrencyCode(this.wireValue, this.symbol);

  static CurrencyCode fromWire(String? raw) {
    final normalized = (raw ?? '').trim().toUpperCase();
    for (final value in CurrencyCode.values) {
      if (value.wireValue == normalized) return value;
    }
    return CurrencyCode.cop;
  }
}

enum ThemePreference {
  auto('auto', 'Automático', ThemeMode.system),
  light('light', 'Claro', ThemeMode.light),
  dark('dark', 'Oscuro', ThemeMode.dark);

  final String wireValue;
  final String labelEs;
  final ThemeMode themeMode;

  const ThemePreference(this.wireValue, this.labelEs, this.themeMode);

  static ThemePreference fromWire(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final value in ThemePreference.values) {
      if (value.wireValue == normalized) return value;
    }
    return ThemePreference.auto;
  }
}

enum MovementFilter {
  all('all', 'Todos'),
  expense('expense', 'Gastos'),
  saving('saving', 'Ahorros'),
  income('income', 'Ingresos'),
  pending('pending', 'Pendientes'),
  other('other', 'Pagos / Transf.');

  final String wireValue;
  final String labelEs;

  const MovementFilter(this.wireValue, this.labelEs);

  static MovementFilter fromWire(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final value in MovementFilter.values) {
      if (value.wireValue == normalized) return value;
    }
    return MovementFilter.all;
  }

  bool matchesTypeAndStatus(MovementType type, MovementStatus status) {
    return switch (this) {
      MovementFilter.all => true,
      MovementFilter.pending => status.isOpenPending,
      MovementFilter.other => type.isSpecialized,
      MovementFilter.expense => type == MovementType.expense,
      MovementFilter.saving => type == MovementType.saving,
      MovementFilter.income => type == MovementType.income,
    };
  }
}

enum SummaryTab {
  categories('cat', 'Categorías'),
  trend('trend', 'Tendencia'),
  accounts('acc', 'Cuentas');

  final String wireValue;
  final String labelEs;

  const SummaryTab(this.wireValue, this.labelEs);
}

enum SyncEntityFamily {
  space('space'),
  goal('goal'),
  movement('movement'),
  profile('profile');

  final String wireValue;

  const SyncEntityFamily(this.wireValue);
}

enum PendingSyncKind {
  upsertSpace('upsert_space', SyncEntityFamily.space, 0),
  upsertGoal('upsert_goal', SyncEntityFamily.goal, 1),
  upsertMovement('upsert_movement', SyncEntityFamily.movement, 2),
  deleteMovement('delete_movement', SyncEntityFamily.movement, 3),
  deleteGoal('delete_goal', SyncEntityFamily.goal, 4),
  upsertProfile('upsert_profile', SyncEntityFamily.profile, 5);

  final String wireValue;
  final SyncEntityFamily family;
  final int flushPriority;

  const PendingSyncKind(this.wireValue, this.family, this.flushPriority);

  static PendingSyncKind fromWire(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final value in PendingSyncKind.values) {
      if (value.wireValue == normalized) return value;
    }
    return PendingSyncKind.upsertProfile;
  }
}
