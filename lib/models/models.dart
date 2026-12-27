import 'dart:math';

import 'package:intl/intl.dart';

import 'enums.dart';

export 'enums.dart';

const List<String> kMonthsEs = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

String genId(String prefix) {
  final rnd = Random();
  final ts = DateTime.now().millisecondsSinceEpoch;
  final tail = List.generate(5, (_) => rnd.nextInt(36).toRadixString(36)).join();
  return '${prefix}_${ts}_$tail';
}

String todayIso() {
  final now = DateTime.now();
  return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
}

String currentYm() => todayIso().substring(0, 7);

/// Returns the month in which the cycle containing [date] started.
String cycleMonth(DateTime date, int startDay) {
  final first = DateTime.utc(date.year, date.month - (date.day < startDay.clamp(1, 28) ? 1 : 0));
  return first.toIso8601String().substring(0, 7);
}

/// COP uses whole pesos. Accept grouped amounts and both decimal separators for USD.
double? parseLedgerAmount(String text, String currency) {
  final input = text.trim();
  final usd = CurrencyCode.fromWire(currency) == CurrencyCode.usd;
  if (RegExp(r'^\d{1,3}(\.\d{3})+(,\d{1,2})?$').hasMatch(input)) {
    if (!usd && input.contains(',')) return null;
    return double.tryParse(input.replaceAll('.', '').replaceAll(',', '.'));
  }
  if (RegExp(r'^\d{1,3}(,\d{3})+(\.\d{1,2})?$').hasMatch(input)) {
    if (!usd && input.contains('.')) return null;
    return double.tryParse(input.replaceAll(',', ''));
  }
  if (!(usd ? RegExp(r'^\d+([.,]\d{1,2})?$') : RegExp(r'^\d+$')).hasMatch(input)) return null;
  return double.tryParse(input.replaceAll(',', '.'));
}

final NumberFormat _copFormatter = NumberFormat.decimalPattern('es_CO');
final NumberFormat _usdFormatter = NumberFormat('#,##0.00', 'en_US');

String formatMoney(num val) {
  final rounded = val.round();
  if (rounded < 0) {
    return '−\$${_copFormatter.format(rounded.abs())}';
  }
  return '\$${_copFormatter.format(rounded)}';
}

String formatCurrency(num val, String currency) {
  if (CurrencyCode.fromWire(currency) == CurrencyCode.usd) {
    final abs = val.abs();
    final sign = val < 0 ? '−' : '';
    final formatted = _usdFormatter.format(abs);
    return '${sign}US\$$formatted';
  }
  return formatMoney(val);
}

(String, String) cycleRangeForYm(String ym, int cycleStartDay) {
  final parts = ym.split('-');
  final year = parts.isNotEmpty
      ? (int.tryParse(parts[0]) ?? DateTime.now().year)
      : DateTime.now().year;
  final month = parts.length > 1 ? (int.tryParse(parts[1]) ?? 1).clamp(1, 12) : 1;
  final day = cycleStartDay.clamp(1, 28);

  String fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  if (day <= 1) {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 0);
    return (fmtDate(start), fmtDate(end));
  }
  final start = DateTime(year, month, day);
  final end = DateTime(year, month + 1, day - 1);
  return (fmtDate(start), fmtDate(end));
}

String shortDateEs(String iso) {
  final parts = iso.split('-');
  if (parts.length < 3) return iso;
  final m = (int.tryParse(parts[1]) ?? 1).clamp(1, 12);
  final d = int.tryParse(parts[2]) ?? 1;
  return '$d ${kMonthsEs[m - 1].substring(0, 3)}';
}

String cycleRangeLabel(String fromIso, String toIso) =>
    '${shortDateEs(fromIso)} – ${shortDateEs(toIso)}';

String formatCompact(num val) {
  final n = val.round();
  final sign = n < 0 ? '−' : '';
  final abs = n.abs();
  if (abs >= 1000000) {
    final m = abs / 1000000.0;
    return '$sign\$${m.toStringAsFixed(abs >= 10000000 ? 0 : 1).replaceAll('.', ',')}M';
  }
  if (abs >= 1000) {
    return '$sign\$${(abs / 1000.0).round()}k';
  }
  return '$sign\$$abs';
}

String monthShortLabel(String ym) {
  final parts = ym.split('-');
  if (parts.length < 2) return ym;
  final y = int.tryParse(parts[0]) ?? DateTime.now().year;
  final m = (int.tryParse(parts[1]) ?? 1).clamp(1, 12);
  final mon = kMonthsEs[m - 1].substring(0, 3);
  return '${mon[0].toUpperCase()}${mon.substring(1)} $y';
}

String monthFullLabel(String ym) {
  final parts = ym.split('-');
  if (parts.length < 2) return ym;
  final y = int.tryParse(parts[0]) ?? DateTime.now().year;
  final m = (int.tryParse(parts[1]) ?? 1).clamp(1, 12);
  final mon = kMonthsEs[m - 1];
  return '${mon[0].toUpperCase()}${mon.substring(1)} $y';
}

final _diacritics = RegExp('[áéíóúàèìòùäëïöüâêîôûñ]');

String normText(String input) {
  const withDia = 'áéíóúàèìòùäëïöüâêîôûñÁÉÍÓÚÀÈÌÒÙÄËÏÖÜÂÊÎÔÛÑ';
  const withoutDia = 'aeiouaeiouaeiouaeiounAEIOUAEIOUAEIOUAEIOUN';
  return input.trim().toLowerCase().replaceAllMapped(
    _diacritics,
    (match) => withoutDia[withDia.indexOf(match[0]!)],
  );
}

class CategoryItem {
  String name;
  String icon;

  CategoryItem({required this.name, required this.icon});

  factory CategoryItem.fromJson(Map<String, dynamic> j) =>
      CategoryItem(name: (j['name'] ?? 'Otros').toString(), icon: (j['icon'] ?? '✨').toString());

  Map<String, dynamic> toJson() => {'name': name, 'icon': icon};
}

class FrequentItem {
  String id;
  String desc;
  String category;
  int amount;
  String account;
  int? day;
  String mode;
  String? startYm;

  FrequentItem({
    required this.id,
    required this.desc,
    required this.category,
    required this.amount,
    required this.account,
    this.day,
    this.mode = 'ask',
    this.startYm,
  });

  factory FrequentItem.fromJson(Map<String, dynamic> j) => FrequentItem(
    id: (j['id'] ?? genId('fq')).toString(),
    desc: (j['desc'] ?? '').toString(),
    category: (j['category'] ?? 'Otros').toString(),
    amount: (num.tryParse(j['amount']?.toString() ?? '0') ?? 0).round(),
    account: (j['account'] ?? 'Efectivo').toString(),
    day: j['day'] != null ? int.tryParse(j['day'].toString()) : null,
    mode: (j['mode'] ?? 'ask').toString(),
    startYm: j['startYm']?.toString(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'desc': desc,
    'category': category,
    'amount': amount,
    'account': account,
    if (day != null) 'day': day,
    'mode': mode,
    if (startYm != null) 'startYm': startYm,
  };
}

class GoalItem {
  String id;
  String name;
  int target;
  double? savedOverride;
  String? linkedAccountId;
  String? achievedAt;

  GoalItem({
    required this.id,
    required this.name,
    required this.target,
    this.savedOverride,
    this.linkedAccountId,
    this.achievedAt,
  });

  factory GoalItem.fromJson(Map<String, dynamic> j) {
    final hasExplicitOverride = j.containsKey('saved_override') || j.containsKey('tracking_mode');
    final rawSaved = hasExplicitOverride ? j['saved_override'] : j['saved'];
    return GoalItem(
      id: (j['id'] ?? genId('goal')).toString(),
      name: (j['name'] ?? 'Meta').toString(),
      target: (num.tryParse(j['target']?.toString() ?? '0') ?? 0).round(),
      savedOverride: rawSaved != null ? double.tryParse(rawSaved.toString()) : null,
      linkedAccountId: j['linked_account_id']?.toString() ?? j['linkedAccountId']?.toString(),
      achievedAt: j['achievedAt']?.toString() ?? j['achieved_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'target': target,
    'saved_override': savedOverride,
    'linked_account_id': ?linkedAccountId,
    'achievedAt': achievedAt,
  };
}

class ApiKeyItem {
  final String id;
  final String name;
  final String keyPrefix;
  final List<String> scopes;
  final DateTime? expiresAt;
  final DateTime? revokedAt;
  final DateTime? lastUsedAt;
  final DateTime createdAt;

  const ApiKeyItem({
    required this.id,
    required this.name,
    required this.keyPrefix,
    required this.scopes,
    required this.createdAt,
    this.expiresAt,
    this.revokedAt,
    this.lastUsedAt,
  });

  bool get isRevoked => revokedAt != null;
  bool get isExpired => expiresAt != null && expiresAt!.isBefore(DateTime.now());
  bool get isActive => !isRevoked && !isExpired;

  factory ApiKeyItem.fromRow(Map<String, dynamic> r) {
    final rawScopes = r['scopes'];
    final parsedScopes = rawScopes is List
        ? rawScopes.map((e) => e.toString()).toList()
        : const ['read', 'write'];
    return ApiKeyItem(
      id: (r['id'] ?? '').toString(),
      name: (r['name'] ?? 'API Key').toString(),
      keyPrefix: (r['key_prefix'] ?? 'gv_live_').toString(),
      scopes: parsedScopes,
      expiresAt: r['expires_at'] != null ? DateTime.tryParse(r['expires_at'].toString()) : null,
      revokedAt: r['revoked_at'] != null ? DateTime.tryParse(r['revoked_at'].toString()) : null,
      lastUsedAt: r['last_used_at'] != null
          ? DateTime.tryParse(r['last_used_at'].toString())
          : null,
      createdAt: DateTime.tryParse((r['created_at'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

class AccountItem {
  final String id;
  final String spaceId;
  final String name;
  final String type; // 'bank' | 'savings' | 'pocket' | 'wallet' | 'cash'
  final String currency; // 'COP' | 'USD'
  final double balance;
  final double? annualRate;
  final bool excluded;
  final String? notes;
  final String? earmarkedLoanId;
  final String? balanceAsOf;

  const AccountItem({
    required this.id,
    required this.spaceId,
    required this.name,
    required this.type,
    required this.currency,
    required this.balance,
    this.annualRate,
    this.excluded = false,
    this.notes,
    this.earmarkedLoanId,
    this.balanceAsOf,
  });

  AccountType get typeEnum => AccountType.fromWire(type);
  CurrencyCode get currencyEnum => CurrencyCode.fromWire(currency);

  double? get estimatedMonthlyYield {
    final rate = annualRate;
    if (rate == null) return null;
    if (rate <= 0 || balance <= 0) return 0.0;
    final monthlyRate = pow(1.0 + rate / 100.0, 1.0 / 12.0) - 1.0;
    return ((balance * monthlyRate) * 100).round() / 100;
  }

  AccountItem copyWith({
    String? id,
    String? spaceId,
    String? name,
    String? type,
    String? currency,
    double? balance,
    double? annualRate,
    bool? excluded,
    String? notes,
    String? earmarkedLoanId,
    String? balanceAsOf,
  }) => AccountItem(
    id: id ?? this.id,
    spaceId: spaceId ?? this.spaceId,
    name: name ?? this.name,
    type: type ?? this.type,
    currency: currency ?? this.currency,
    balance: balance ?? this.balance,
    annualRate: annualRate ?? this.annualRate,
    excluded: excluded ?? this.excluded,
    notes: notes ?? this.notes,
    earmarkedLoanId: earmarkedLoanId ?? this.earmarkedLoanId,
    balanceAsOf: balanceAsOf ?? this.balanceAsOf,
  );

  factory AccountItem.fromJson(Map<String, dynamic> j) => AccountItem(
    id: (j['id'] ?? '').toString(),
    spaceId: (j['space_id'] ?? 'space_main').toString(),
    name: (j['name'] ?? '').toString(),
    type: (j['type'] ?? 'bank').toString(),
    currency: (j['currency'] ?? 'COP').toString().toUpperCase(),
    balance: double.tryParse(j['balance']?.toString() ?? '0') ?? 0.0,
    annualRate: (j['annual_rate'] ?? j['yield_rate']) != null
        ? double.tryParse((j['annual_rate'] ?? j['yield_rate']).toString())
        : null,
    excluded: j['excluded'] == true,
    notes: j['notes']?.toString(),
    earmarkedLoanId: j['earmarked_loan_id']?.toString(),
    balanceAsOf: j['balance_as_of']?.toString(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'space_id': spaceId,
    'name': name,
    'type': type,
    'currency': currency,
    'balance': balance,
    'annual_rate': annualRate,
    'excluded': excluded,
    'notes': notes,
    'earmarked_loan_id': earmarkedLoanId,
    'balance_as_of': balanceAsOf,
  };
}

class CreditCardItem {
  final String id;
  final String spaceId;
  final String name;
  final double limit;
  final double statementBalance;
  final double currentBalance;
  final int? cutDay;
  final int? dueDay;
  final double minimumPayment;
  final double? annualRate;
  final String currency;

  const CreditCardItem({
    required this.id,
    required this.spaceId,
    required this.name,
    required this.limit,
    required this.statementBalance,
    required this.currentBalance,
    this.cutDay,
    this.dueDay,
    required this.minimumPayment,
    this.annualRate,
    required this.currency,
  });

  CurrencyCode get currencyEnum => CurrencyCode.fromWire(currency);

  factory CreditCardItem.fromJson(Map<String, dynamic> j) => CreditCardItem(
    id: (j['id'] ?? '').toString(),
    spaceId: (j['space_id'] ?? 'space_main').toString(),
    name: (j['name'] ?? '').toString(),
    limit: double.tryParse((j['limit'] ?? j['credit_limit'])?.toString() ?? '0') ?? 0.0,
    statementBalance: double.tryParse(j['statement_balance']?.toString() ?? '0') ?? 0.0,
    currentBalance: double.tryParse(j['current_balance']?.toString() ?? '0') ?? 0.0,
    cutDay: j['cut_day'] != null ? int.tryParse(j['cut_day'].toString()) : null,
    dueDay: j['due_day'] != null ? int.tryParse(j['due_day'].toString()) : null,
    minimumPayment: double.tryParse(j['minimum_payment']?.toString() ?? '0') ?? 0.0,
    annualRate: (j['annual_rate'] ?? j['interest_rate'] ?? j['rate']) != null
        ? double.tryParse((j['annual_rate'] ?? j['interest_rate'] ?? j['rate']).toString())
        : null,
    currency: (j['currency'] ?? 'COP').toString().toUpperCase(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'space_id': spaceId,
    'name': name,
    'limit': limit,
    'statement_balance': statementBalance,
    'current_balance': currentBalance,
    'cut_day': cutDay,
    'due_day': dueDay,
    'minimum_payment': minimumPayment,
    'annual_rate': annualRate,
    'currency': currency,
  };
}

class LoanItem {
  final String id;
  final String spaceId;
  final String name;
  final double principal;
  final double balance;
  final String currency;
  final double? annualRate;
  final int? termMonths;
  final double? cuota;
  final String? firstDueDate;
  final int? paymentDay;
  final String? account;
  final int paidCount;
  final int? remainingInstallments;
  final String? nextDueDate;
  final String? notes;

  const LoanItem({
    required this.id,
    required this.spaceId,
    required this.name,
    required this.principal,
    required this.balance,
    required this.currency,
    this.annualRate,
    this.termMonths,
    this.cuota,
    this.firstDueDate,
    this.paymentDay,
    this.account,
    required this.paidCount,
    this.remainingInstallments,
    this.nextDueDate,
    this.notes,
  });

  CurrencyCode get currencyEnum => CurrencyCode.fromWire(currency);

  factory LoanItem.fromJson(Map<String, dynamic> j) => LoanItem(
    id: (j['id'] ?? '').toString(),
    spaceId: (j['space_id'] ?? 'space_main').toString(),
    name: (j['name'] ?? '').toString(),
    principal: double.tryParse(j['principal']?.toString() ?? '0') ?? 0.0,
    balance: double.tryParse((j['balance'] ?? j['outstanding'])?.toString() ?? '0') ?? 0.0,
    currency: (j['currency'] ?? 'COP').toString().toUpperCase(),
    annualRate: j['annual_rate'] != null ? double.tryParse(j['annual_rate'].toString()) : null,
    termMonths: j['term_months'] != null ? int.tryParse(j['term_months'].toString()) : null,
    cuota: j['cuota'] != null ? double.tryParse(j['cuota'].toString()) : null,
    firstDueDate: j['first_due_date']?.toString(),
    paymentDay: j['payment_day'] != null ? int.tryParse(j['payment_day'].toString()) : null,
    account: j['account']?.toString(),
    paidCount: int.tryParse(j['paid_count']?.toString() ?? '0') ?? 0,
    remainingInstallments: j['remaining_installments'] != null
        ? int.tryParse(j['remaining_installments'].toString())
        : null,
    nextDueDate: (j['next_due_date'] ?? j['next_due'])?.toString(),
    notes: j['notes']?.toString(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'space_id': spaceId,
    'name': name,
    'principal': principal,
    'balance': balance,
    'currency': currency,
    'annual_rate': annualRate,
    'term_months': termMonths,
    'cuota': cuota,
    'first_due_date': firstDueDate,
    'payment_day': paymentDay,
    'account': account,
    'paid_count': paidCount,
    'remaining_installments': remainingInstallments,
    'next_due_date': nextDueDate,
    'notes': notes,
  };
}

class RecurringItem {
  final String id;
  final String spaceId;
  final String desc;
  final int amount;
  final String category;
  final String? account;
  final String? creditCard;
  final int day;
  final bool active;
  final String? nextDueDate;
  final String? lastPaidDate;

  const RecurringItem({
    required this.id,
    required this.spaceId,
    required this.desc,
    required this.amount,
    required this.category,
    this.account,
    this.creditCard,
    required this.day,
    required this.active,
    this.nextDueDate,
    this.lastPaidDate,
  });

  factory RecurringItem.fromJson(Map<String, dynamic> j) => RecurringItem(
    id: (j['id'] ?? '').toString(),
    spaceId: (j['space_id'] ?? 'space_main').toString(),
    desc: (j['desc'] ?? '').toString(),
    amount: (num.tryParse(j['amount']?.toString() ?? '0') ?? 0).round(),
    category: (j['category'] ?? 'Otros').toString(),
    account: j['account']?.toString(),
    creditCard: j['credit_card']?.toString(),
    day: int.tryParse(j['day']?.toString() ?? '1') ?? 1,
    active: j['active'] != false,
    nextDueDate: j['next_due_date']?.toString(),
    lastPaidDate: j['last_paid_date']?.toString(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'space_id': spaceId,
    'desc': desc,
    'amount': amount,
    'category': category,
    'account': account,
    'credit_card': creditCard,
    'day': day,
    'active': active,
    'next_due_date': nextDueDate,
    'last_paid_date': lastPaidDate,
  };
}

class SpaceModel {
  String id;
  String name;
  String emoji;
  List<CategoryItem> categories;
  List<String> accounts;
  List<String> creditCards;
  List<String> sources;
  List<FrequentItem> frequents;
  Map<String, int> budgets;
  List<String> recSkipped;
  List<GoalItem> goals;
  int cycleStartDay;

  SpaceModel({
    required this.id,
    required this.name,
    required this.emoji,
    required this.categories,
    required this.accounts,
    List<String>? creditCards,
    required this.sources,
    required this.frequents,
    required this.budgets,
    required this.recSkipped,
    required this.goals,
    this.cycleStartDay = 1,
  }) : creditCards = creditCards ?? [];

  String iconForCategory(String? catName) {
    if (catName == null) return '✨';
    for (final c in categories) {
      if (normText(c.name) == normText(catName)) return c.icon;
    }
    return '✨';
  }

  factory SpaceModel.fromTemplate(String tpl, {String? customName, bool first = false}) {
    final id = first ? 'space_main' : genId('sp');
    if (tpl == 'zero') {
      return SpaceModel(
        id: id,
        name: customName ?? 'Mi espacio',
        emoji: '✨',
        categories: [CategoryItem(name: 'General', icon: '✨')],
        accounts: ['Principal', 'Nequi', 'Nu Bank', 'Lulo Bank', 'ARQ', 'Morse'],
        creditCards: [],
        sources: ['Ingreso'],
        frequents: [],
        budgets: {},
        recSkipped: [],
        goals: [],
      );
    }
    return SpaceModel(
      id: id,
      name: customName ?? 'Personal',
      emoji: '💰',
      categories: [
        CategoryItem(name: 'Vivienda', icon: '🏠'),
        CategoryItem(name: 'Mercado', icon: '🛒'),
        CategoryItem(name: 'Comida', icon: '🍔'),
        CategoryItem(name: 'Transporte', icon: '🚗'),
        CategoryItem(name: 'Suscripciones', icon: '📱'),
        CategoryItem(name: 'Salud', icon: '🩺'),
        CategoryItem(name: 'Educación', icon: '📚'),
        CategoryItem(name: 'Ocio', icon: '🎉'),
        CategoryItem(name: 'Ropa', icon: '👕'),
        CategoryItem(name: 'Deudas', icon: '💳'),
        CategoryItem(name: 'Regalos', icon: '🎁'),
        CategoryItem(name: 'Otros', icon: '✨'),
      ],
      accounts: ['Efectivo', 'Nequi', 'Nu Bank', 'Lulo Bank', 'ARQ', 'Morse'],
      creditCards: [],
      sources: ['Salario', 'Freelance', 'Inversiones', 'Otros'],
      frequents: [
        FrequentItem(
          id: genId('fq'),
          desc: 'Almuerzo',
          category: 'Comida',
          amount: 22000,
          account: 'Nequi',
        ),
        FrequentItem(
          id: genId('fq'),
          desc: 'Café',
          category: 'Comida',
          amount: 8000,
          account: 'Efectivo',
        ),
        FrequentItem(
          id: genId('fq'),
          desc: 'Transporte',
          category: 'Transporte',
          amount: 15000,
          account: 'Nequi',
        ),
      ],
      budgets: {},
      recSkipped: [],
      goals: [
        GoalItem(id: genId('goal'), name: 'Fondo de emergencia', target: 5000000),
        GoalItem(id: genId('goal'), name: 'Viaje', target: 3000000),
      ],
    );
  }

  factory SpaceModel.fromRow(Map<String, dynamic> r, List<GoalItem> spaceGoals) {
    final rawCats = (r['categories'] as List?) ?? [];
    final rawAccts = (r['accounts'] as List?) ?? [];
    final rawCards = (r['credit_cards'] as List?) ?? (r['creditCards'] as List?) ?? [];
    final rawSrcs = (r['sources'] as List?) ?? [];
    final rawFreqs = (r['frequents'] as List?) ?? [];
    final rawBudgets = (r['budgets'] as Map?) ?? {};
    final rawSkipped = (r['rec_skipped'] as List?) ?? (r['recSkipped'] as List?) ?? [];

    final budgetsMap = <String, int>{};
    rawBudgets.forEach((k, v) {
      final n = (num.tryParse(v.toString()) ?? 0).round();
      if (n > 0) budgetsMap[k.toString()] = n;
    });

    return SpaceModel(
      id: (r['id'] ?? 'space_main').toString(),
      name: (r['name'] ?? 'Mi espacio').toString(),
      emoji: (r['emoji'] ?? '💰').toString(),
      categories: rawCats
          .map((e) => CategoryItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      accounts: rawAccts.map((e) => e.toString()).toList(),
      creditCards: rawCards.map((e) => e.toString()).toList(),
      sources: rawSrcs.map((e) => e.toString()).toList(),
      frequents: rawFreqs
          .map((e) => FrequentItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      budgets: budgetsMap,
      recSkipped: rawSkipped.map((e) => e.toString()).toList(),
      goals: spaceGoals,
      cycleStartDay:
          (int.tryParse((r['cycle_start_day'] ?? r['cycleStartDay'] ?? '1').toString()) ?? 1).clamp(
            1,
            28,
          ),
    );
  }

  Map<String, dynamic> toRow() => {
    'id': id,
    'name': name,
    'emoji': emoji,
    'categories': categories.map((c) => c.toJson()).toList(),
    'accounts': accounts,
    'credit_cards': creditCards,
    'sources': sources,
    'frequents': frequents.map((f) => f.toJson()).toList(),
    'budgets': budgets,
    'rec_skipped': recSkipped,
    'cycle_start_day': cycleStartDay,
  };
}

class FxInfo {
  final String ccy;
  final double amount;
  final double rate;

  const FxInfo({required this.ccy, required this.amount, required this.rate});

  factory FxInfo.fromJson(Map<String, dynamic> j) => FxInfo(
    ccy: (j['ccy'] ?? 'USD').toString(),
    amount: double.tryParse(j['amount']?.toString() ?? '0') ?? 0,
    rate: double.tryParse(j['rate']?.toString() ?? '4200') ?? 4200,
  );

  Map<String, dynamic> toJson() => {'ccy': ccy, 'amount': amount, 'rate': rate};
}

final NumberFormat _copDecimalFormatter = NumberFormat('#,##0.00', 'es_CO');

/// Formats balance adjustment amounts preserving sign and centavos when available.
String formatAdjustmentAmount(MovementModel m) {
  final fx = m.fx;
  final isUsd = fx != null && CurrencyCode.fromWire(fx.ccy) == CurrencyCode.usd;
  if (isUsd) {
    final signed = m.signedAmount;
    if (signed != null) {
      final sign = signed > 0 ? '+' : (signed < 0 ? '−' : '');
      return '$sign${_usdFormatter.format(signed.abs()).replaceFirst(RegExp(r'^'), 'US\$')}';
    }
    return '± ${formatCurrency(fx.amount, CurrencyCode.usd.wireValue)}';
  }
  final signed = m.signedAmount;
  if (signed == null) {
    return '± ${formatMoney(m.amount)}';
  }
  final sign = signed > 0 ? '+' : (signed < 0 ? '−' : '');
  final abs = signed.abs();
  final formatted = (abs % 1) > 0.0001 ? '\$${_copDecimalFormatter.format(abs)}' : formatMoney(abs);
  return '$sign$formatted';
}

class MovementModel {
  String id;
  String space;
  String date;
  String? dueDate;
  String type; // 'expense' | 'saving' | 'income' | 'transfer' | 'adjustment' | 'card_payment' | 'loan_payment'
  String desc;
  int amount;
  double? signedAmount;
  String? category;
  String? account;
  String paymentMethod; // 'account' | 'credit_card'
  String status; // 'paid' | 'pending' | 'planned' | 'cancelled'
  String? goalId;
  String? source;
  String? externalRef;
  Map<String, dynamic>? installments;
  FxInfo? fx;
  // A COP transaction against a USD account must reverse at the original rate.
  double? accountRate;
  String? autoBank;
  String? autoRaw;
  bool autoReviewed;

  MovementType get typeEnum => MovementType.fromWire(type);
  MovementStatus get statusEnum => MovementStatus.fromWire(status);
  PaymentMethod get paymentMethodEnum => PaymentMethod.fromWire(paymentMethod);

  bool get isSpecializedType => typeEnum.isSpecialized;

  MovementModel({
    required this.id,
    required this.space,
    required this.date,
    this.dueDate,
    required this.type,
    required this.desc,
    required this.amount,
    this.signedAmount,
    this.category,
    this.account,
    this.paymentMethod = 'account',
    this.status = 'paid',
    this.goalId,
    this.source,
    this.externalRef,
    this.installments,
    this.fx,
    this.accountRate,
    this.autoBank,
    this.autoRaw,
    this.autoReviewed = true,
  });

  factory MovementModel.fromRow(Map<String, dynamic> r) {
    FxInfo? fxInfo;
    if (r['orig_currency'] != null) {
      fxInfo = FxInfo(
        ccy: r['orig_currency'].toString(),
        amount: double.tryParse(r['orig_amount']?.toString() ?? '0') ?? 0,
        rate: double.tryParse(r['fx_rate']?.toString() ?? '4200') ?? 4200,
      );
    } else if (r['fx'] is Map) {
      fxInfo = FxInfo.fromJson(Map<String, dynamic>.from(r['fx'] as Map));
    }

    return MovementModel(
      id: (r['id'] ?? genId('mv')).toString(),
      space: (r['space_id'] ?? r['space'] ?? 'space_main').toString(),
      date: (r['date'] ?? todayIso()).toString(),
      dueDate: (r['due_date'] ?? r['dueDate'])?.toString(),
      type: (r['type'] ?? 'expense').toString(),
      desc: (r['desc'] ?? '').toString(),
      amount: (num.tryParse(r['amount']?.toString() ?? '0') ?? 0).round(),
      signedAmount: r['signed_amount'] != null
          ? double.tryParse(r['signed_amount'].toString())
          : null,
      category: r['category']?.toString(),
      account: r['account']?.toString(),
      paymentMethod: (r['payment_method'] ?? r['paymentMethod'] ?? 'account').toString(),
      status: (r['status'] ?? 'paid').toString(),
      goalId: (r['goal_id'] ?? r['goalId'])?.toString(),
      source: r['source']?.toString(),
      externalRef: (r['external_ref'] ?? r['externalRef'])?.toString(),
      installments: r['installments'] is Map
          ? Map<String, dynamic>.from(r['installments'] as Map)
          : null,
      fx: fxInfo,
      accountRate: double.tryParse(r['fx_rate']?.toString() ?? ''),
      autoBank: (r['auto_bank'] ?? r['autoBank'])?.toString(),
      autoRaw: (r['auto_raw'] ?? r['autoRaw'])?.toString(),
      autoReviewed: (r['auto_reviewed'] ?? r['autoReviewed']) != false,
    );
  }

  Map<String, dynamic> toRow() => {
    'id': id,
    'space_id': space,
    'date': date,
    if (dueDate != null) 'due_date': dueDate,
    'type': type,
    'desc': desc.isEmpty ? null : desc,
    'amount': amount,
    if (signedAmount != null) 'signed_amount': signedAmount,
    'category': category,
    'account': account,
    'payment_method': paymentMethod,
    'status': status,
    'goal_id': goalId,
    'source': source,
    if (externalRef != null) 'external_ref': externalRef,
    if (installments != null) 'installments': installments,
    'orig_currency': fx?.ccy,
    'orig_amount': fx?.amount,
    'fx_rate': fx?.rate ?? accountRate,
    'auto_bank': autoBank,
    'auto_raw': autoRaw,
    'auto_reviewed': autoReviewed,
  };
}

class BankSample {
  final String bank;
  final String pkg;
  final String title;
  final String text;

  const BankSample({
    required this.bank,
    required this.pkg,
    required this.title,
    required this.text,
  });
}

const List<BankSample> kBankSamples = [
  BankSample(
    bank: 'Nequi',
    pkg: 'com.nequi.MobileApp',
    title: 'Nequi',
    text: 'Pagaste \$ 28.500,00 en CORRAL GOURMET con tu Nequi',
  ),
  BankSample(
    bank: 'Nu Bank',
    pkg: 'com.nu.production',
    title: 'Nu',
    text: 'Compra aprobada por \$ 64.900,00 en MERCADO EXITO con tu Moradita',
  ),
  BankSample(
    bank: 'Lulo Bank',
    pkg: 'com.lulobank.app',
    title: 'Lulo Bank',
    text: 'Compraste \$ 18.400 en UBER TRIP con tu tarjeta Lulo',
  ),
  BankSample(
    bank: 'ARQ',
    pkg: 'com.arq.app',
    title: 'ARQ',
    text: 'Compra aprobada por US\$ 14.99 en NETFLIX.COM con tu tarjeta ARQ',
  ),
  BankSample(
    bank: 'Morse',
    pkg: 'com.morse.app',
    title: 'Morse',
    text: 'Pago realizado por \$ 35.000 en RAPPI con Morse',
  ),
];

class BankParseResult {
  final bool ok;
  final bool ignored;
  final String? reason;
  final String bank;
  final String desc;
  final int amount;
  final String category;
  final String account;
  final bool accountAdded;
  final FxInfo? fx;
  final String raw;

  const BankParseResult({
    required this.ok,
    this.ignored = false,
    this.reason,
    this.bank = 'Banco',
    this.desc = '',
    this.amount = 0,
    this.category = 'Otros',
    this.account = '',
    this.accountAdded = false,
    this.fx,
    this.raw = '',
  });
}

class BankNotificationParser {
  static BankParseResult parse({
    required String rawText,
    String rawTitle = '',
    String rawApp = '',
    required SpaceModel space,
    required double fxRate,
  }) {
    final full = '$rawApp $rawTitle $rawText'.trim();
    final lower = full.toLowerCase();

    final ignoreRe = RegExp(
      r'(clave dinamica|clave dinámica|codigo de verificacion|código de verificación|codigo de seguridad|\botp\b|iniciaste sesion|iniciaste sesión|rechazad[ao]|declinad[ao]|fallid[ao]|fondos insuficientes|saldo insuficiente|recibiste|te enviaron|te transfirieron)',
      caseSensitive: false,
    );
    if (ignoreRe.hasMatch(lower)) {
      return const BankParseResult(
        ok: false,
        ignored: true,
        reason: 'Notificación informativa o no es un gasto realizado',
      );
    }

    final payRe = RegExp(
      r'(pagaste|pago|compraste|compra|enviaste|transferiste|transferencia|retiraste|retiro|aprobada|exitos[ao]|realizaste|spent|paid|payment|purchase|cargo|debito|débito)',
      caseSensitive: false,
    );
    if (!payRe.hasMatch(lower)) {
      return const BankParseResult(
        ok: false,
        ignored: true,
        reason: 'El texto no corresponde a un pago o compra',
      );
    }

    var bank = 'Banco';
    if (RegExp(r'(nequi|com\.nequi)', caseSensitive: false).hasMatch(lower)) {
      bank = 'Nequi';
    } else if (RegExp(
      r'(lulobank|lulo\s*bank|\blulo\b|com\.lulobank)',
      caseSensitive: false,
    ).hasMatch(lower)) {
      bank = 'Lulo Bank';
    } else if (RegExp(
      r'(\barq\b|com\.arq|littio|co\.littio)',
      caseSensitive: false,
    ).hasMatch(lower)) {
      bank = 'ARQ';
    } else if (RegExp(
      r'(\bmorse\b|com\.morse|dolarapp|dollar\s*app)',
      caseSensitive: false,
    ).hasMatch(lower)) {
      bank = 'Morse';
    } else if (RegExp(
      r'(nubank|\bnu\b|moradita|com\.nu\.)',
      caseSensitive: false,
    ).hasMatch(lower)) {
      bank = 'Nu Bank';
    } else if (lower.contains('bancolombia')) {
      bank = 'Bancolombia';
    } else if (lower.contains('daviplata')) {
      bank = 'Daviplata';
    }

    final isUsd =
        RegExp(
          r'(us\$|\busd\b|\busdc\b|\busdt\b|dolares|dólares)',
          caseSensitive: false,
        ).hasMatch(lower) &&
        !RegExp(r'\bcop\b', caseSensitive: false).hasMatch(lower);

    final bodyAndTitle = '$rawText $rawTitle';
    final amtRe1 = RegExp(
      r'(?:US\$|COP|\$|USD|por|de|of|paid|spent)\s*([0-9]{1,3}(?:[.,][0-9]{3})*(?:[.,][0-9]{1,2})?|[0-9]+(?:[.,][0-9]{1,2})?)',
      caseSensitive: false,
    );
    final amtRe2 = RegExp(r'([0-9]{1,3}(?:\.[0-9]{3})+|[0-9]{4,}|[0-9]+\.[0-9]{2})');
    final mAmt = amtRe1.firstMatch(bodyAndTitle) ?? amtRe2.firstMatch(bodyAndTitle);
    if (mAmt == null) {
      return const BankParseResult(
        ok: false,
        ignored: true,
        reason: 'No se detectó un monto válido en la notificación',
      );
    }

    var numStr = mAmt.group(1) ?? '0';
    double origAmount = 0;
    int amountCop = 0;
    final rate = fxRate > 0 ? fxRate : 4200.0;

    if (isUsd) {
      numStr = numStr.replaceAll(',', '.').replaceAll(RegExp(r'[^0-9.]'), '');
      origAmount = double.tryParse(numStr) ?? 0;
      amountCop = (origAmount * rate).round();
    } else {
      numStr = numStr.replaceFirst(RegExp(r'[.,][0-9]{2}$'), '').replaceAll(RegExp(r'[^0-9]'), '');
      amountCop = int.tryParse(numStr) ?? 0;
      origAmount = amountCop.toDouble();
    }

    if (amountCop <= 0) {
      return const BankParseResult(ok: false, ignored: true, reason: 'El monto detectado es 0');
    }

    var desc = '';
    final descRe = RegExp(
      r'(?:compra(?:\s+aprobada)?\s+en|pagaste\s+.*?\s+en|pago(?:\s+exitoso|\s+aprobado|\s+realizado)?\s+.*?\s+en|compraste\s+.*?\s+en|en\s+el\s+comercio|\ben\s+|\bat\s+|enviaste\s+.*?\s+a\s+|transferiste\s+.*?\s+a\s+|transferencia(?:\s+exitosa|\s+enviada)?\s+.*?\s+a\s+)([A-Za-zÁÉÍÓÚÑáéíóúñ0-9 ._*&-]{2,40})',
      caseSensitive: false,
    );
    final mDesc = descRe.firstMatch(rawText);
    if (mDesc != null && mDesc.group(1) != null) {
      desc = mDesc
          .group(1)!
          .replaceFirst(
            RegExp(
              r'\s+(con\s+(?:tu|nequi|nu|nubank|lulo|lulobank|arq|morse|tarjeta|billetera)|por\s+\$|por\s+valor|el\s+d[ií]a|a\s+las|exitos[ao]|desde\s+tu).*$',
              caseSensitive: false,
            ),
            '',
          )
          .replaceAll(RegExp(r'^[ .,:-]+|[ .,:-]+$'), '')
          .trim();
    }
    if (desc.length < 2) desc = 'Pago $bank';

    var targetCat = 'Otros';
    if (RegExp(
      r'(rappi|didi\s*food|uber\s*eats|restaurante|crepes|mcdonald|corral|starbucks|juan\s*valdez|cafe|café|panaderia|almuerzo|cena|pizza|sushi|burger|kfc|subway|frisby|popsy|antojo)',
      caseSensitive: false,
    ).hasMatch(lower)) {
      targetCat = 'Comida';
    } else if (RegExp(
      r'(exito|éxito|carulla|jumbo|olimpica|olímpica|d1|tiendas\s*d1|ara|alkosto|makro|pricesmart|mercado|supermercado|fruver|oxxo|farmatodo)',
      caseSensitive: false,
    ).hasMatch(lower)) {
      targetCat = 'Mercado';
    } else if (RegExp(
      r'(uber|didi|cabify|indrive|picap|gasolina|terpel|primax|texaco|biomax|peaje|flypass|gopass|transmilenio|metro|civica|cívica|parqueadero|taxi)',
      caseSensitive: false,
    ).hasMatch(lower)) {
      targetCat = 'Transporte';
    } else if (RegExp(
      r'(netflix|spotify|youtube|google|apple|icloud|amazon\s*prime|disney|hbo|max|openai|chatgpt|claude|cursor|github|playstation|xbox|steam|canva|adobe|microsoft|suscripcion|suscripción)',
      caseSensitive: false,
    ).hasMatch(lower)) {
      targetCat = 'Suscripciones';
    } else if (RegExp(
      r'(cruz\s*verde|drogueria|droguería|la\s*rebaja|pasteur|cafam|colsubsidio|eps|sura|sanitas|medicina|farmacia|consulta|odontolog|smartfit|bodytech|gym|gimnasio)',
      caseSensitive: false,
    ).hasMatch(lower)) {
      targetCat = 'Salud';
    } else if (RegExp(
      r'(arriendo|epm|enel|codensa|vanti|acueducto|triple\s*a|claro|movistar|tigo|wom|etb|servicios|administracion|administración)',
      caseSensitive: false,
    ).hasMatch(lower)) {
      targetCat = 'Vivienda';
    } else if (RegExp(
      r'(zara|h&m|adidas|nike|falabella|arturo\s*calle|gef|punto\s*blanco|velez|vélez|shein|ropa|calzado)',
      caseSensitive: false,
    ).hasMatch(lower)) {
      targetCat = 'Ropa';
    } else if (RegExp(r'(cine|cinecolombia|procinal|cinemark|bar|discoteca|boleta|tuboleta|taquillalive|eticket|concierto|juego)', caseSensitive: false).hasMatch(lower)) {
      targetCat = 'Ocio';
    }

    String chosenCat = 'Otros';
    final catMatch = space.categories
        .where((c) => normText(c.name) == normText(targetCat))
        .toList();
    if (catMatch.isNotEmpty) {
      chosenCat = catMatch.first.name;
    } else if (space.categories.isNotEmpty) {
      final fallback = space.categories
          .where((c) => ['otros', 'general', 'compras'].contains(normText(c.name)))
          .toList();
      chosenCat = fallback.isNotEmpty ? fallback.first.name : space.categories.first.name;
    }

    String? matchedAcct;
    for (final a in space.accounts) {
      final na = normText(a);
      final nb = normText(bank);
      if (na == nb ||
          (bank == 'Nu Bank' && ['nu', 'nubank', 'nu bank', 'tarjeta nu'].contains(na)) ||
          (bank == 'Lulo Bank' && ['lulo', 'lulo bank', 'lulobank'].contains(na)) ||
          (bank == 'ARQ' && ['arq', 'littio'].contains(na))) {
        matchedAcct = a;
        break;
      }
    }

    var acctAdded = false;
    if (matchedAcct == null) {
      matchedAcct = bank;
      if (!space.accounts.contains(matchedAcct)) {
        space.accounts.add(matchedAcct);
        acctAdded = true;
      }
    }

    return BankParseResult(
      ok: true,
      bank: bank,
      desc: desc,
      amount: amountCop,
      category: chosenCat,
      account: matchedAcct,
      accountAdded: acctAdded,
      fx: isUsd ? FxInfo(ccy: 'USD', amount: origAmount, rate: rate) : null,
      raw: rawText.trim(),
    );
  }
}
