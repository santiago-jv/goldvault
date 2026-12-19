import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';

class CloudSnapshot {
  final List<Map<String, dynamic>> spaces;
  final List<Map<String, dynamic>> goals;
  final List<Map<String, dynamic>> movements;
  final Map<String, dynamic>? profile;
  final List<Map<String, dynamic>> accounts;
  final List<Map<String, dynamic>> creditCards;
  final List<Map<String, dynamic>> loans;
  final List<Map<String, dynamic>> recurring;
  final double? fxRateUsdCop;

  const CloudSnapshot({
    required this.spaces,
    required this.goals,
    required this.movements,
    this.profile,
    this.accounts = const [],
    this.creditCards = const [],
    this.loans = const [],
    this.recurring = const [],
    this.fxRateUsdCop,
  });
}

abstract class GoldVaultCloudAdapter {
  Future<CloudSnapshot> fetchAll();
  Future<void> upsertProfile(Map<String, dynamic> row);
  Future<void> upsertSpace(Map<String, dynamic> row);
  Future<void> upsertGoal(Map<String, dynamic> row);
  Future<void> deleteGoal(String goalId);
  Future<void> upsertMovement(Map<String, dynamic> row);
  Future<void> deleteMovement(String movementId);
}

class SupabaseCloudAdapter implements GoldVaultCloudAdapter {
  final SupabaseClient Function() _clientProvider;

  SupabaseCloudAdapter(this._clientProvider);

  SupabaseClient get _sb => _clientProvider();

  @override
  Future<CloudSnapshot> fetchAll() async {
    final resSpaces = await _sb.from('spaces').select();
    final resGoals = await _sb.from('goals').select();
    final resMovs = await _sb.from('movements').select();
    final resProf = await _sb
        .from('profiles')
        .select('display_name,avatar,webhook_token,default_space_id')
        .maybeSingle();

    return CloudSnapshot(
      spaces: (resSpaces as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      goals: (resGoals as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      movements: (resMovs as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      profile: resProf != null ? Map<String, dynamic>.from(resProf as Map) : null,
    );
  }

  @override
  Future<void> upsertProfile(Map<String, dynamic> row) async {
    await _sb.from('profiles').upsert(row, onConflict: 'user_id');
  }

  @override
  Future<void> upsertSpace(Map<String, dynamic> row) async {
    await _sb.from('spaces').upsert(row, onConflict: 'user_id,id');
  }

  @override
  Future<void> upsertGoal(Map<String, dynamic> row) async {
    await _sb.from('goals').upsert(row, onConflict: 'user_id,id');
  }

  @override
  Future<void> deleteGoal(String goalId) async {
    await _sb.from('goals').delete().eq('id', goalId);
  }

  @override
  Future<void> upsertMovement(Map<String, dynamic> row) async {
    await _sb.from('movements').upsert(row, onConflict: 'user_id,id');
  }

  @override
  Future<void> deleteMovement(String movementId) async {
    await _sb.from('movements').delete().eq('id', movementId);
  }
}

/// Cloud adapter that routes 100% of GoldVault data operations through `goldvault-api`
/// (Cloudflare Workers) authenticated with the user's Supabase Google OAuth session JWT.
class ApiCloudAdapter implements GoldVaultCloudAdapter {
  final String baseUrl;
  final String? Function() tokenProvider;
  final http.Client _http;

  ApiCloudAdapter({required this.baseUrl, required this.tokenProvider, http.Client? client})
    : _http = client ?? http.Client();

  Map<String, String> _headers() {
    final token = tokenProvider();
    if (token == null || token.isEmpty) {
      throw StateError('Missing authenticated session token for GoldVault API.');
    }
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
  }

  static const Duration _httpTimeout = Duration(seconds: 15);

  Uri _uri(String path) {
    final cleanBase = baseUrl.replaceAll(RegExp(r'/+$'), '');
    final parsed = Uri.parse('$cleanBase$path');
    final isLocal = parsed.host == 'localhost' || parsed.host == '127.0.0.1';
    if (!isLocal && parsed.scheme != 'https') {
      throw StateError('GoldVault API requires HTTPS for remote endpoints.');
    }
    return parsed;
  }

  Future<Map<String, dynamic>> _decodeOrThrow(http.Response res) async {
    final decoded = res.body.isNotEmpty
        ? Map<String, dynamic>.from(jsonDecode(res.body) as Map)
        : <String, dynamic>{};
    if (res.statusCode >= 400 || decoded['ok'] == false) {
      throw Exception(decoded['error'] ?? 'GoldVault API error (${res.statusCode})');
    }
    return decoded;
  }

  @override
  Future<CloudSnapshot> fetchAll() async {
    final res = await _http
        .get(_uri('/api/v1/bootstrap'), headers: _headers())
        .timeout(_httpTimeout);
    final data = await _decodeOrThrow(res);
    return CloudSnapshot(
      spaces: (data['spaces'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      goals: (data['goals'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      movements: (data['movements'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      profile: data['profile'] != null ? Map<String, dynamic>.from(data['profile'] as Map) : null,
      accounts: (data['accounts'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      creditCards: (data['credit_cards'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      loans: (data['loans'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      recurring: (data['recurring'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      fxRateUsdCop: data['fx_rate_usd_cop'] != null
          ? double.tryParse(data['fx_rate_usd_cop'].toString())
          : null,
    );
  }

  @override
  Future<void> upsertProfile(Map<String, dynamic> row) async {
    final res = await _http
        .put(
          _uri('/api/v1/profile'),
          headers: _headers(),
          body: jsonEncode({'display_name': row['display_name'], 'avatar': row['avatar']}),
        )
        .timeout(_httpTimeout);
    await _decodeOrThrow(res);
  }

  Future<void> _put(String collection, Map<String, dynamic> row) async {
    final id = Uri.encodeComponent(row['id'].toString());
    const readOnly = {'id', 'user_id', 'created_at', 'updated_at', 'deleted_at', 'installments'};
    final body = Map<String, dynamic>.of(row)..removeWhere((key, _) => readOnly.contains(key));
    final res = await _http
        .put(_uri('/api/v1/$collection/$id'), headers: _headers(), body: jsonEncode(body))
        .timeout(_httpTimeout);
    await _decodeOrThrow(res);
  }

  Future<void> _delete(String collection, String id) async {
    final res = await _http
        .delete(_uri('/api/v1/$collection/${Uri.encodeComponent(id)}'), headers: _headers())
        .timeout(_httpTimeout);
    // The previous request may have succeeded before its response was lost.
    if (res.statusCode == 404) {
      final data = jsonDecode(res.body);
      if (data is Map &&
          data['error'] == (collection == 'goals' ? 'Goal not found.' : 'Movement not found.')) {
        return;
      }
    }
    await _decodeOrThrow(res);
  }

  @override
  Future<void> upsertSpace(Map<String, dynamic> row) => _put('spaces', row);
  @override
  Future<void> upsertGoal(Map<String, dynamic> row) => _put('goals', row);
  @override
  Future<void> deleteGoal(String goalId) => _delete('goals', goalId);
  @override
  Future<void> upsertMovement(Map<String, dynamic> row) => _put('movements', row);
  @override
  Future<void> deleteMovement(String movementId) => _delete('movements', movementId);
}

class PendingSyncOp {
  final String kind;
  final String entityId;
  final Map<String, dynamic> payload;
  final String queuedAt;

  const PendingSyncOp({
    required this.kind,
    required this.entityId,
    required this.payload,
    required this.queuedAt,
  });

  String get entityFamily {
    if (kind.endsWith('_space')) return 'space';
    if (kind.endsWith('_goal')) return 'goal';
    if (kind.endsWith('_movement')) return 'movement';
    return 'profile';
  }

  int get flushPriority {
    switch (kind) {
      case 'upsert_space':
        return 0;
      case 'upsert_goal':
        return 1;
      case 'upsert_movement':
        return 2;
      case 'delete_movement':
        return 3;
      case 'delete_goal':
        return 4;
      case 'upsert_profile':
      default:
        return 5;
    }
  }

  factory PendingSyncOp.fromJson(Map<String, dynamic> j) => PendingSyncOp(
    kind: (j['kind'] ?? 'upsert_profile').toString(),
    entityId: (j['entityId'] ?? 'profile').toString(),
    payload: j['payload'] is Map
        ? Map<String, dynamic>.from(j['payload'] as Map)
        : <String, dynamic>{},
    queuedAt: (j['queuedAt'] ?? DateTime.now().toIso8601String()).toString(),
  );

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'entityId': entityId,
    'payload': payload,
    'queuedAt': queuedAt,
  };
}

class GoldVaultState extends ChangeNotifier {
  static const String sbUrl = 'https://spjvxvmhosptezmteypm.supabase.co';
  static const String sbKey = 'sb_publishable_uXP3oxhMoUXdsMDdIv71Cg_L1SA4C6B';
  static const String prodWebUrl = 'https://goldvault-app.vercel.app';
  static const MethodChannel _bankChannel = MethodChannel('app.goldvault/bank_notifications');
  static const String _pendingOpsKey = 'gv_pending_sync_ops';

  static const String apiBaseUrl = String.fromEnvironment(
    'GOLDVAULT_API_URL',
    defaultValue: 'https://goldvault-api.vercel.app',
  );
  static const bool useApiBackend = bool.fromEnvironment('GOLDVAULT_USE_API', defaultValue: true);

  late final GoldVaultCloudAdapter _cloud;
  final Future<bool> Function()? onlineChecker;

  GoldVaultState({GoldVaultCloudAdapter? cloud, this.onlineChecker}) {
    _cloud =
        cloud ??
        (useApiBackend
            ? ApiCloudAdapter(baseUrl: apiBaseUrl, tokenProvider: () => session?.accessToken)
            : SupabaseCloudAdapter(() => sb));
  }

  bool get supportsBankNotifications => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get isNativeIos => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  SupabaseClient get sb => Supabase.instance.client;
  Session? _session;
  Session? get session => _session;
  int _epoch = 0;
  int _revision = 0;
  SharedPreferences? _prefs;
  Future<bool>? _activeFlush;
  bool _disposed = false;

  set session(Session? next) {
    final previous = _session?.user.id;
    _session = next;
    if (next?.user.id == previous) return;
    _epoch++;
    _activeSync = null;
    _activeFlush = null;
    _resyncRequested = false;
    loadingCloud = cloudSynced = loadingApiKeys = false;
    syncError = authError = apiKeysError = null;
    lastSyncedAt = null;
    lastDeletedMovement = null;
    displayName = avatarUrl = null;
    apiKeys = [];
    movFilter = 'all';
    movQuery = '';
    _selectedYm = null;
    curSpaceId = 'space_main';
    fxRate = 4200;
    _pendingOps.clear();
    spaces = {};
    movements = [];
    accounts = [];
    creditCards = [];
    loans = [];
    recurring = [];
    _invalidateDerivedCaches();
    final prefs = _prefs;
    webhookToken = '';
    if (prefs == null) return;
    if (previous != null && prefs.getString('${_pendingOpsKey}_$previous') == null) {
      unawaited(prefs.remove('gv_cache_$previous'));
    }
    if (previous != null || prefs.getString('gv_webhook_owner') != next?.user.id) {
      unawaited(prefs.remove('gv_webhook_token'));
      unawaited(prefs.remove('gv_webhook_owner'));
    }
    if (next != null) _restoreUser(prefs, next.user.id);
  }

  void _restoreUser(SharedPreferences prefs, String uid) {
    final scopedKey = 'gv_webhook_token_$uid';
    final scoped = prefs.getString(scopedKey);
    if (scoped != null && scoped.isNotEmpty) {
      webhookToken = scoped;
    } else if (prefs.getString('gv_webhook_owner') == uid) {
      final legacy = prefs.getString('gv_webhook_token');
      webhookToken = (legacy != null && legacy.isNotEmpty) ? legacy : _generateToken();
      unawaited(prefs.setString(scopedKey, webhookToken));
      unawaited(prefs.remove('gv_webhook_token'));
      unawaited(prefs.remove('gv_webhook_owner'));
    } else {
      webhookToken = _generateToken();
      unawaited(prefs.setString(scopedKey, webhookToken));
    }
    _loadLocalCache(prefs, uid);
    _loadPendingOps(prefs, uid);
  }

  bool initialized = false;
  bool loadingCloud = false;
  bool cloudSynced = false;
  bool isOnline = true;
  String? authError;
  String? syncError;
  DateTime? lastSyncedAt;

  Map<String, SpaceModel> spaces = {};
  String curSpaceId = 'space_main';
  List<MovementModel> movements = [];
  List<AccountItem> accounts = [];
  List<CreditCardItem> creditCards = [];
  List<LoanItem> loans = [];
  List<RecurringItem> recurring = [];
  String? _selectedYm;
  String get ym => _selectedYm ?? cycleMonth(DateTime.now(), curSpace.cycleStartDay);
  set ym(String value) => _selectedYm = value;
  String movFilter = 'all';
  String movQuery = '';

  String themePref = 'auto'; // 'auto' | 'light' | 'dark'
  double fxRate = 4200.0;

  String? displayName;
  String? avatarUrl;
  String webhookToken = '';

  // Native Android state (NotificationListenerService)
  bool androidPermissionGranted = false;
  bool androidListenerToggleOn = true;

  MovementModel? lastDeletedMovement;
  final List<PendingSyncOp> _pendingOps = [];
  StreamSubscription<AuthState>? _authSub;
  Timer? _connectivityTimer;
  Future<bool>? _activeSync;
  bool _resyncRequested = false;
  bool _supabaseReady = false;
  String? _lastUserId;

  int get pendingSyncCount => _pendingOps.length;
  bool get hasPendingSync => _pendingOps.isNotEmpty;
  List<PendingSyncOp> get pendingSyncOps => List.unmodifiable(_pendingOps);

  ThemeMode get themeMode {
    if (themePref == 'light') return ThemeMode.light;
    if (themePref == 'dark') return ThemeMode.dark;
    return ThemeMode.system;
  }

  SpaceModel get curSpace {
    if (spaces.containsKey(curSpaceId)) return spaces[curSpaceId]!;
    if (spaces.isNotEmpty) {
      curSpaceId = spaces.keys.first;
      return spaces[curSpaceId]!;
    }
    return SpaceModel.fromTemplate('complete', first: true);
  }

  /// True while the user is authenticated and has no local spaces yet,
  /// and we have not confirmed an empty account from the cloud.
  bool get needsInitialSync => session != null && !cloudSynced && spaces.isEmpty;

  /// Only send the user to Onboarding after a verified successful cloud sync
  /// returned zero spaces (never after a sync error or before sync finishes).
  bool get needsOnboarding =>
      session != null && !loadingCloud && cloudSynced && syncError == null && spaces.isEmpty;

  // Derived-collection memoization caches (cleared on every notifyListeners).
  int _cacheVersion = 0;
  int _cachedForVersion = -1;
  String? _cachedSpaceId;
  String? _cachedYm;
  int? _cachedCycleStartDay;
  List<MovementModel>? _spaceMovementsCache;
  List<MovementModel>? _monthMovementsCache;
  List<MovementModel>? _activeMonthMovementsCache;
  int? _openingBalanceCache;

  void _invalidateDerivedCaches() {
    _cacheVersion++;
    _spaceMovementsCache = null;
    _monthMovementsCache = null;
    _activeMonthMovementsCache = null;
    _openingBalanceCache = null;
  }

  void _ensureCacheValid() {
    final sp = curSpace;
    if (_cachedForVersion != _cacheVersion ||
        _cachedSpaceId != sp.id ||
        _cachedYm != ym ||
        _cachedCycleStartDay != sp.cycleStartDay) {
      _spaceMovementsCache = null;
      _monthMovementsCache = null;
      _activeMonthMovementsCache = null;
      _openingBalanceCache = null;
      _cachedForVersion = _cacheVersion;
      _cachedSpaceId = sp.id;
      _cachedYm = ym;
      _cachedCycleStartDay = sp.cycleStartDay;
    }
  }

  @override
  void notifyListeners() {
    if (_disposed) return;
    _invalidateDerivedCaches();
    super.notifyListeners();
  }

  List<MovementModel> get spaceMovements {
    _ensureCacheValid();
    return _spaceMovementsCache ??= movements.where((m) => m.space == curSpace.id).toList();
  }

  List<AccountItem> get spaceAccounts => accounts.where((a) => a.spaceId == curSpace.id).toList();

  List<CreditCardItem> get spaceCreditCards =>
      creditCards.where((c) => c.spaceId == curSpace.id).toList();

  List<LoanItem> get spaceLoans => loans.where((l) => l.spaceId == curSpace.id).toList();

  List<RecurringItem> get spaceRecurring =>
      recurring.where((r) => r.spaceId == curSpace.id && r.active).toList();

  bool get usesCustomCycle => curSpace.cycleStartDay > 1;

  (String, String) get activeCycleRange => cycleRangeForYm(ym, curSpace.cycleStartDay);

  String get cycleFrom => activeCycleRange.$1;
  String get cycleTo => activeCycleRange.$2;

  List<MovementModel> get monthMovements {
    _ensureCacheValid();
    if (_monthMovementsCache != null) return _monthMovementsCache!;
    final (fromDate, toDate) = activeCycleRange;
    return _monthMovementsCache = spaceMovements
        .where((m) => m.date.compareTo(fromDate) >= 0 && m.date.compareTo(toDate) <= 0)
        .toList();
  }

  List<MovementModel> get activeMonthMovements {
    _ensureCacheValid();
    return _activeMonthMovementsCache ??= monthMovements
        .where((m) => m.status != 'cancelled')
        .toList();
  }

  int get monthIncome => activeMonthMovements
      .where((m) => m.type == 'income' && m.status == 'paid')
      .fold(0, (a, x) => a + x.amount);

  List<MovementModel> get pendingIncomeMovements => activeMonthMovements
      .where((m) => m.type == 'income' && (m.status == 'pending' || m.status == 'planned'))
      .toList();

  int get pendingIncomeTotal => pendingIncomeMovements.fold(0, (a, x) => a + x.amount);

  int get monthExpense => activeMonthMovements
      .where((m) => m.type == 'expense' && m.status == 'paid')
      .fold(0, (a, x) => a + x.amount);

  int get monthSaving => activeMonthMovements
      .where((m) => m.type == 'saving' && m.status == 'paid')
      .fold(0, (a, x) => a + x.amount);

  int get pendingExpenseTotal => activeMonthMovements
      .where(
        (m) =>
            (m.type == 'expense' || m.type == 'saving') &&
            (m.status == 'pending' || m.status == 'planned'),
      )
      .fold(0, (a, x) => a + x.amount);

  int get monthDebtPayments => activeMonthMovements
      .where((m) => m.status == 'paid' && (m.type == 'card_payment' || m.type == 'loan_payment'))
      .fold(0, (a, x) => a + x.amount);

  List<({LoanItem loan, String dueDate, int amount})> get scheduledLoanPayments {
    final (fromDate, toDate) = activeCycleRange;
    final list = <({LoanItem loan, String dueDate, int amount})>[];
    for (final ln in spaceLoans) {
      if (ln.balance <= 0) continue;
      final due = ln.nextDueDate;
      final cuota = ln.cuota;
      if (due != null &&
          cuota != null &&
          cuota > 0 &&
          due.compareTo(fromDate) >= 0 &&
          due.compareTo(toDate) <= 0) {
        list.add((
          loan: ln,
          dueDate: due,
          amount: (ln.currency == 'USD' ? cuota * fxRate : cuota).round(),
        ));
      }
    }
    list.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return list;
  }

  int get scheduledLoanPaymentsTotal => scheduledLoanPayments.fold(0, (a, item) => a + item.amount);

  int get openingBalance {
    _ensureCacheValid();
    if (_openingBalanceCache != null) return _openingBalanceCache!;
    final fromDate = cycleFrom;
    var sum = 0;
    for (final m in spaceMovements) {
      if (m.status != 'paid' || m.date.compareTo(fromDate) >= 0) continue;
      if (m.type == 'income') {
        sum += m.amount;
      } else if (m.type == 'expense' ||
          m.type == 'saving' ||
          m.type == 'card_payment' ||
          m.type == 'loan_payment') {
        sum -= m.amount;
      }
    }
    return _openingBalanceCache = sum;
  }

  int get monthAvailable => monthIncome - monthExpense - monthSaving;

  int get monthCommitted =>
      monthExpense + monthSaving + monthDebtPayments + scheduledLoanPaymentsTotal;

  int get monthFreeCash => monthIncome - monthCommitted;

  int get monthProjectedFreeCash =>
      (monthIncome + pendingIncomeTotal) -
      (monthExpense +
          monthSaving +
          monthDebtPayments +
          scheduledLoanPaymentsTotal +
          pendingExpenseTotal);

  int get totalCardsDebtCop {
    var total = 0.0;
    for (final c in spaceCreditCards) {
      total += c.currency == 'USD' ? c.currentBalance * fxRate : c.currentBalance;
    }
    return total.round();
  }

  int get totalLoansDebtCop {
    var total = 0.0;
    for (final l in spaceLoans) {
      total += l.currency == 'USD' ? l.balance * fxRate : l.balance;
    }
    return total.round();
  }

  int get totalLiquidBalanceCop {
    var total = 0.0;
    for (final a in spaceAccounts) {
      total += a.currency == 'USD' ? a.balance * fxRate : a.balance;
    }
    return total.round();
  }

  int get pocketsBalanceCop {
    var total = 0.0;
    for (final a in spaceAccounts) {
      if (a.type == 'pocket') {
        total += a.currency == 'USD' ? a.balance * fxRate : a.balance;
      }
    }
    return total.round();
  }

  int get savingsBalanceCop {
    var total = 0.0;
    for (final a in spaceAccounts) {
      if (a.type == 'savings' || a.type == 'pocket') {
        total += a.currency == 'USD' ? a.balance * fxRate : a.balance;
      }
    }
    return total.round();
  }

  int get totalDebtCop {
    var total = 0.0;
    for (final c in spaceCreditCards) {
      total += c.currency == 'USD' ? c.currentBalance * fxRate : c.currentBalance;
    }
    for (final l in spaceLoans) {
      total += l.currency == 'USD' ? l.balance * fxRate : l.balance;
    }
    return total.round();
  }

  List<MovementModel> get pendingMovements => activeMonthMovements
      .where((m) => (m.status == 'pending' || m.status == 'planned') && m.type != 'income')
      .toList();

  List<MovementModel> get unreviewedBankMovements =>
      spaceMovements
          .where(
            (m) =>
                m.autoBank != null &&
                m.autoBank!.isNotEmpty &&
                !m.autoReviewed &&
                m.status != 'cancelled',
          )
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

  int goalSaved(String goalId) => spaceMovements
      .where((m) => m.type == 'saving' && m.goalId == goalId && m.status == 'paid')
      .fold(0, (a, x) => a + x.amount);

  int goalPending(String goalId) => spaceMovements
      .where(
        (m) =>
            m.type == 'saving' &&
            m.goalId == goalId &&
            (m.status == 'pending' || m.status == 'planned'),
      )
      .fold(0, (a, x) => a + x.amount);

  String goalName(String? goalId) {
    if (goalId == null) return '';
    for (final g in curSpace.goals) {
      if (g.id == goalId) return g.name;
    }
    return '';
  }

  Future<bool> _ensureSupabaseInitialized() async {
    if (_supabaseReady) return true;
    try {
      // Check if Supabase was already initialized externally
      Supabase.instance.client;
      _supabaseReady = true;
      return true;
    } catch (_) {}
    try {
      await Supabase.initialize(
        url: sbUrl,
        // ignore: deprecated_member_use
        anonKey: sbKey,
      ).timeout(const Duration(seconds: 6));
      _supabaseReady = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> bootstrap() async {
    // Run Supabase SDK init and SharedPreferences load concurrently to shave startup latency.
    final results = await Future.wait<dynamic>([
      _ensureSupabaseInitialized(),
      SharedPreferences.getInstance().then<SharedPreferences?>((p) => p).catchError((_) => null),
    ]);
    await init(preloadedPrefs: results[1] as SharedPreferences?);
  }

  void _attachAuthListener() {
    if (_authSub != null || !_supabaseReady) return;
    try {
      session = sb.auth.currentSession;
      _lastUserId = session?.user.id;
      _authSub = sb.auth.onAuthStateChange.listen((data) {
        final nextSession = data.session;
        final nextUserId = nextSession?.user.id;
        final userChanged = nextUserId != _lastUserId;
        session = nextSession;
        _lastUserId = nextUserId;
        authError = null;
        if (nextSession == null) {
          cloudSynced = false;
          syncError = null;
          loadingCloud = false;
          notifyListeners();
        } else {
          if (userChanged) {
            cloudSynced = false;
            syncError = null;
          }
          loadingCloud = true;
          notifyListeners();
          syncAll();
        }
      });
    } catch (_) {}
  }

  Future<void> init({SharedPreferences? preloadedPrefs}) async {
    try {
      final prefs = preloadedPrefs ?? await SharedPreferences.getInstance();
      themePref = prefs.getString('gv_theme') ?? 'auto';
      _prefs = prefs;
      androidListenerToggleOn = prefs.getBool('gv_bank_listener_on') ?? true;
      if (session != null) _restoreUser(prefs, session!.user.id);
    } catch (_) {}

    _attachAuthListener();
    if (session == null && _prefs != null) {
      unawaited(_prefs!.remove('gv_webhook_token'));
      unawaited(_prefs!.remove('gv_webhook_owner'));
    }

    if (session != null) {
      loadingCloud = true;
    }
    initialized = true;
    notifyListeners();

    if (supportsBankNotifications) {
      _setupAndroidChannel();
      refreshAndroidPermission();
    }

    // Relaxed connectivity polling (45s) avoids needless background wakeups and battery drain.
    checkOnlineStatus();
    _connectivityTimer = Timer.periodic(const Duration(seconds: 45), (_) => checkOnlineStatus());

    if (session != null) {
      // /api/v1/bootstrap already delivers live fx_rate_usd_cop, avoiding an extra startup request.
      syncAll();
    } else {
      fetchFxRate();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    _authSub?.cancel();
    _connectivityTimer?.cancel();
    super.dispose();
  }

  String _generateToken() {
    final rnd = Random.secure();
    final hex = List.generate(20, (_) => rnd.nextInt(16).toRadixString(16)).join();
    return 'vaq_$hex';
  }

  void _setupAndroidChannel() {
    _bankChannel.setMethodCallHandler((call) async {
      if (call.method == 'onBankNotification' && call.arguments is Map) {
        final map = Map<String, dynamic>.from(call.arguments as Map);
        final pkg = (map['pkg'] ?? '').toString();
        final title = (map['title'] ?? '').toString();
        final text = (map['text'] ?? '').toString();
        if (text.isNotEmpty || title.isNotEmpty) {
          ingestBankNotification(rawText: text, rawTitle: title, rawApp: pkg);
        }
      } else if (call.method == 'onAuthDeepLink' && call.arguments != null) {
        final rawUrl = call.arguments.toString();
        await handleAuthDeepLink(rawUrl);
      }
    });
    _checkInitialAuthDeepLink();
  }

  Future<void> _checkInitialAuthDeepLink() async {
    if (!supportsBankNotifications) return;
    try {
      final initialLink = await _bankChannel.invokeMethod<String>('getInitialAuthDeepLink');
      if (initialLink != null && initialLink.isNotEmpty) {
        await handleAuthDeepLink(initialLink);
      }
    } catch (_) {}
  }

  Future<void> handleAuthDeepLink(String rawUrl) async {
    if (rawUrl.isEmpty) return;
    await _ensureSupabaseInitialized();
    _attachAuthListener();
    try {
      final uri = Uri.parse(rawUrl);
      final hasCode = uri.queryParameters.containsKey('code');
      final hasToken = uri.fragment.contains('access_token=');
      final hasError = uri.queryParameters.containsKey('error') || uri.fragment.contains('error=');

      if (hasError) {
        final errDesc =
            uri.queryParameters['error_description'] ?? 'Autenticación cancelada o inválida';
        authError = errDesc;
        notifyListeners();
        return;
      }

      if (hasCode || hasToken) {
        final response = await sb.auth.getSessionFromUrl(uri);
        session = response.session;
        _lastUserId = session?.user.id;
        authError = null;
        loadingCloud = true;
        notifyListeners();
        await syncAll();
      }
    } catch (_) {
      // Fallback: if Supabase SDK already processed the deep link internally, refresh session
      if (_supabaseReady) {
        final current = sb.auth.currentSession;
        if (current != null) {
          session = current;
          _lastUserId = current.user.id;
          authError = null;
          loadingCloud = true;
          notifyListeners();
          await syncAll();
        }
      }
    }
  }

  Future<void> refreshAndroidPermission() async {
    if (!supportsBankNotifications) return;
    try {
      final enabled =
          await _bankChannel.invokeMethod<bool>('isNotificationServiceEnabled') ?? false;
      if (enabled != androidPermissionGranted) {
        androidPermissionGranted = enabled;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> openAndroidNotificationSettings() async {
    if (!supportsBankNotifications) return;
    try {
      await _bankChannel.invokeMethod('openNotificationSettings');
    } catch (_) {}
  }

  Future<void> openAndroidAppDetailsSettings() async {
    if (!supportsBankNotifications) return;
    try {
      await _bankChannel.invokeMethod('openAppDetailsSettings');
    } catch (_) {}
  }

  Future<void> setAndroidListenerToggle(bool val) async {
    androidListenerToggleOn = val;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('gv_bank_listener_on', val);
    notifyListeners();
  }

  int _consecutiveOfflineChecks = 0;

  Future<bool> checkOnlineStatus({bool manual = false}) async {
    final wasOffline = !isOnline;
    var reachable = false;
    try {
      if (onlineChecker != null) {
        reachable = await onlineChecker!();
      } else {
        final res = await http
            .get(Uri.parse('$sbUrl/auth/v1/health'), headers: {'apikey': sbKey})
            .timeout(const Duration(seconds: 8));
        reachable = res.statusCode < 500;
      }
    } catch (_) {
      reachable = false;
    }

    if (reachable) {
      _consecutiveOfflineChecks = 0;
      isOnline = true;
    } else {
      _consecutiveOfflineChecks += 1;
      // Avoid kicking Android users to OfflineGuardScreen on a single transient cellular/Wi-Fi blip.
      if (onlineChecker != null || manual || !initialized || _consecutiveOfflineChecks >= 3) {
        isOnline = false;
      }
    }

    if (isOnline && !_supabaseReady && _cloud is SupabaseCloudAdapter) {
      await _ensureSupabaseInitialized();
      _attachAuthListener();
    }

    if (wasOffline == isOnline || manual) notifyListeners();

    final shouldRecoverSync =
        isOnline &&
        session != null &&
        (manual || wasOffline || !cloudSynced || hasPendingSync || syncError != null);
    if (shouldRecoverSync) {
      await syncAll();
    }
    return isOnline;
  }

  Future<void> fetchFxRate() async {
    try {
      final res = await http.get(Uri.parse('https://open.er-api.com/v6/latest/USD'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final cop = data['rates']?['COP'];
        if (cop is num && cop.isFinite && cop > 0) {
          fxRate = cop.toDouble();
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  Future<void> setThemePref(String pref) async {
    themePref = pref;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('gv_theme', pref);
    notifyListeners();
  }

  void shiftMonth(int delta) {
    final parts = ym.split('-');
    var y = int.tryParse(parts[0]) ?? DateTime.now().year;
    var m = (int.tryParse(parts[1]) ?? 1) + delta;
    while (m < 1) {
      m += 12;
      y--;
    }
    while (m > 12) {
      m -= 12;
      y++;
    }
    ym = '$y-${m.toString().padLeft(2, '0')}';
    notifyListeners();
  }

  void setMovFilter(String f) {
    if (movFilter == f) return;
    movFilter = f;
    super.notifyListeners();
  }

  void setMovQuery(String q) {
    if (movQuery == q) return;
    movQuery = q;
    super.notifyListeners();
  }

  Future<void> googleLogin() async {
    if (!await checkOnlineStatus()) return;
    if (!await _ensureSupabaseInitialized()) {
      authError = 'No se pudo conectar con el servidor de autenticación. Intenta de nuevo.';
      notifyListeners();
      return;
    }
    _attachAuthListener();
    authError = null;
    notifyListeners();
    try {
      if (kIsWeb) {
        await sb.auth.signInWithOAuth(OAuthProvider.google, redirectTo: Uri.base.origin);
      } else {
        // Use the authorized web origin with ?apk_redirect=1 so Supabase never falls back
        // to the web app even if goldvault:// is not manually added in Supabase Redirect URLs.
        // The web index.html immediately bounces the auth code/token to goldvault://login-callback.
        await sb.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: '$prodWebUrl/?apk_redirect=1',
          authScreenLaunchMode: LaunchMode.externalApplication,
        );
      }
    } catch (e) {
      authError = 'No se pudo iniciar con Google: $e';
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      if (_supabaseReady) {
        await sb.auth.signOut();
      }
    } catch (_) {}
    session = null;
    _lastUserId = null;
    notifyListeners();
  }

  void _loadLocalCache(SharedPreferences prefs, String uid) {
    try {
      final raw = prefs.getString('gv_cache_$uid');
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      List<Map<String, dynamic>> rows(String field) =>
          (data[field] as List).cast<Map<String, dynamic>>();
      curSpaceId = data['current'] as String;
      spaces = {
        for (final row in rows('spaces'))
          row['id'] as String: SpaceModel.fromRow(
            row,
            (row['goals'] as List).cast<Map<String, dynamic>>().map(GoalItem.fromJson).toList(),
          ),
      };
      movements = rows('movements').map(MovementModel.fromRow).toList();
      accounts = rows('accounts').map(AccountItem.fromJson).toList();
      creditCards = rows('cards').map(CreditCardItem.fromJson).toList();
      loans = rows('loans').map(LoanItem.fromJson).toList();
      recurring = rows('recurring').map(RecurringItem.fromJson).toList();
      final rate = (data['fx'] as num?)?.toDouble();
      if (rate != null && rate.isFinite && rate > 0) fxRate = rate;
    } on FormatException {
      syncError = 'No se pudo leer la copia local. Vuelve a sincronizar.';
    } on TypeError {
      syncError = 'La copia local necesita actualizarse.';
    }
  }

  Future<void> _saveLocalCache() async {
    final uid = session?.user.id;
    if (uid == null) return;
    final epoch = _epoch;
    try {
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      if (epoch != _epoch) return;
      await prefs.setString(
        'gv_cache_$uid',
        jsonEncode({
          'current': curSpaceId,
          'spaces': spaces.values
              .map((v) => {...v.toRow(), 'goals': v.goals.map((g) => g.toJson()).toList()})
              .toList(),
          'movements': movements.map((m) => m.toRow()).toList(),
          'accounts': accounts.map((a) => a.toJson()).toList(),
          'cards': creditCards.map((c) => c.toJson()).toList(),
          'loans': loans.map((l) => l.toJson()).toList(),
          'recurring': recurring.map((r) => r.toJson()).toList(),
          'fx': fxRate,
        }),
      );
    } catch (_) {
      if (epoch == _epoch) syncError = 'No se pudo actualizar la copia local.';
    }
  }

  void _loadPendingOps(SharedPreferences prefs, String uid) {
    try {
      final key = '${_pendingOpsKey}_$uid';
      final scoped = prefs.getString(key);
      final raw = scoped ?? prefs.getString(_pendingOpsKey);
      if (raw == null) return;
      final decoded = (jsonDecode(raw) as List)
          .cast<Map<String, dynamic>>()
          .map(PendingSyncOp.fromJson)
          .toList();
      // Older upserts carry an owner. Never replay an unowned delete across accounts.
      final owned = decoded.where((op) => op.payload['user_id'] == uid);
      _pendingOps.addAll(owned);
      if (scoped == null && _pendingOps.isNotEmpty) {
        unawaited(_migrateQueue(prefs, uid, decoded));
      }
    } catch (_) {
      syncError = 'No se pudo leer la cola de cambios.';
    }
  }

  Future<void> _migrateQueue(
    SharedPreferences prefs,
    String uid,
    List<PendingSyncOp> legacy,
  ) async {
    final saved = await prefs.setString('${_pendingOpsKey}_$uid', jsonEncode(_pendingOps));
    if (!saved) return;
    legacy.removeWhere((op) => op.payload['user_id'] == uid);
    if (legacy.isEmpty) {
      await prefs.remove(_pendingOpsKey);
    } else {
      await prefs.setString(_pendingOpsKey, jsonEncode(legacy));
    }
  }

  Future<void> _savePendingOps() async {
    final uid = session?.user.id;
    if (uid == null) return;
    final epoch = _epoch;
    try {
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      if (epoch != _epoch) return;
      final key = '${_pendingOpsKey}_$uid';
      final saved = _pendingOps.isEmpty
          ? await prefs.remove(key)
          : await prefs.setString(key, jsonEncode(_pendingOps));
      if (!saved && epoch == _epoch) syncError = 'No se pudo guardar la cola en este dispositivo.';
    } catch (_) {
      if (epoch == _epoch) syncError = 'No se pudo guardar la cola en este dispositivo.';
    }
  }

  Future<void> _enqueuePendingOp(PendingSyncOp op) async {
    _pendingOps.removeWhere(
      (existing) => existing.entityFamily == op.entityFamily && existing.entityId == op.entityId,
    );
    _pendingOps.add(op);
    await _savePendingOps();
  }

  String _formatSyncFailure(Object err, {String action = 'sincronizar tus datos'}) {
    final msg = err.toString().toLowerCase();
    if (msg.contains('jwt') ||
        msg.contains('401') ||
        msg.contains('unauthorized') ||
        msg.contains('expired')) {
      return 'Tu sesión expiró al $action. Reintenta o vuelve a iniciar sesión.';
    }
    if (msg.contains('timeout') ||
        msg.contains('socket') ||
        msg.contains('failed host lookup') ||
        msg.contains('connection')) {
      return 'Conexión inestable al $action. Tus cambios locales están a salvo; reintenta cuando mejore la señal.';
    }
    return 'No se pudo $action con la nube. Tus cambios locales siguen guardados.';
  }

  Future<bool> _executePendingOp(PendingSyncOp op) async {
    final uid = session?.user.id;
    if (uid == null || op.payload['user_id'] != uid) throw StateError('Invalid queue owner');
    switch (op.kind) {
      case 'upsert_space':
        final row = Map<String, dynamic>.from(op.payload);
        row['updated_at'] = DateTime.now().toIso8601String();
        await _cloud.upsertSpace(row);
        return true;
      case 'upsert_goal':
        final row = Map<String, dynamic>.from(op.payload);
        row['updated_at'] = DateTime.now().toIso8601String();
        await _cloud.upsertGoal(row);
        return true;
      case 'delete_goal':
        await _cloud.deleteGoal(op.entityId);
        return true;
      case 'upsert_movement':
        final row = Map<String, dynamic>.from(op.payload);
        row['updated_at'] = DateTime.now().toIso8601String();
        await _cloud.upsertMovement(row);
        return true;
      case 'delete_movement':
        await _cloud.deleteMovement(op.entityId);
        return true;
      case 'upsert_profile':
        final row = Map<String, dynamic>.from(op.payload);
        row['updated_at'] = DateTime.now().toIso8601String();
        await _cloud.upsertProfile(row);
        return true;
      default:
        return true;
    }
  }

  /// Flushes queued offline/failed writes in causal order before any remote pull.
  /// Returns true only when all pending operations have been confirmed by the cloud.
  Future<bool> _flushPendingOps() async {
    if (_pendingOps.isEmpty) return true;
    if (!isOnline || session == null) return false;
    final active = _activeFlush;
    if (active != null) return active;
    final epoch = _epoch;
    final future = _drainQueue(epoch);
    _activeFlush = future;
    try {
      return await future;
    } finally {
      if (identical(_activeFlush, future)) _activeFlush = null;
    }
  }

  Future<bool> _drainQueue(int epoch) async {
    while (epoch == _epoch && _pendingOps.isNotEmpty && isOnline) {
      final op = _pendingOps.reduce((a, b) => a.flushPriority <= b.flushPriority ? a : b);
      try {
        await _executePendingOp(op);
        if (epoch != _epoch) return false;
        // A newer edit may have replaced this exact operation during the request.
        _pendingOps.remove(op);
        await _savePendingOps();
      } catch (e) {
        if (epoch != _epoch) return false;
        if (!_pendingOps.contains(op)) continue;
        syncError = _formatSyncFailure(e, action: 'subir cambios pendientes');
        return false;
      }
    }
    return epoch == _epoch && !hasPendingSync;
  }

  Future<void> _write(String kind, String id, Map<String, dynamic> payload) async {
    final uid = session?.user.id;
    if (uid == null) return;
    final epoch = _epoch;
    _revision++;
    await _enqueuePendingOp(
      PendingSyncOp(
        kind: kind,
        entityId: id,
        payload: {...payload, 'user_id': uid},
        queuedAt: DateTime.now().toIso8601String(),
      ),
    );
    if (epoch != _epoch) return;
    final flushed = await _flushPendingOps();
    if (epoch != _epoch) return;
    if (flushed && cloudSynced && !hasPendingSync) syncError = null;
    notifyListeners();
  }

  Future<bool> retrySync() async {
    if (!isOnline) {
      final online = await checkOnlineStatus(manual: true);
      return online && syncError == null && !hasPendingSync;
    }
    return syncAll();
  }

  Future<bool> syncAll() async {
    if (session == null) return false;
    if (_activeSync != null) {
      _resyncRequested = true;
      return _activeSync!;
    }

    final future = _runSyncAll();
    _activeSync = future;
    bool ok = false;
    bool shouldResync = false;
    try {
      ok = await future;
      shouldResync = identical(_activeSync, future) && _resyncRequested && session != null;
    } finally {
      if (identical(_activeSync, future)) {
        _activeSync = null;
        _resyncRequested = false;
      }
    }
    if (shouldResync) {
      return syncAll();
    }
    return ok;
  }

  Future<bool> _runSyncAll() async {
    if (session == null || !isOnline) return false;
    final epoch = _epoch;
    loadingCloud = true;
    notifyListeners();
    try {
      if (_cloud is SupabaseCloudAdapter && !await _ensureSupabaseInitialized()) {
        syncError = 'No se pudo inicializar la conexión con la nube. Reintenta en unos segundos.';
        return false;
      }

      // 1. Always push queued local mutations before pulling remote state
      // so unsynced user edits are never overwritten by stale cloud rows.
      if (epoch != _epoch) return false;
      final revision = _revision;
      final flushed = await _flushPendingOps();
      if (epoch != _epoch || !flushed) {
        return false;
      }

      // 2. Pull fresh state from cloud
      final snapshot = await _cloud.fetchAll();
      if (epoch != _epoch) return false;
      if (revision != _revision || hasPendingSync) {
        _resyncRequested = true;
        return false;
      }

      final goalsBySpace = <String, List<GoalItem>>{};
      for (final map in snapshot.goals) {
        final spId = (map['space_id'] ?? 'space_main').toString();
        goalsBySpace.putIfAbsent(spId, () => []).add(GoalItem.fromJson(map));
      }

      final remoteSpaces = <String, SpaceModel>{};
      for (final map in snapshot.spaces) {
        final id = (map['id'] ?? 'space_main').toString();
        remoteSpaces[id] = SpaceModel.fromRow(map, goalsBySpace[id] ?? []);
      }

      final remoteMovs = <MovementModel>[];
      for (final map in snapshot.movements) {
        remoteMovs.add(MovementModel.fromRow(map));
      }

      spaces = remoteSpaces;
      movements = remoteMovs;
      accounts = snapshot.accounts.map(AccountItem.fromJson).toList();
      creditCards = snapshot.creditCards.map(CreditCardItem.fromJson).toList();
      loans = snapshot.loans.map(LoanItem.fromJson).toList();
      recurring = snapshot.recurring.map(RecurringItem.fromJson).toList();
      if (snapshot.fxRateUsdCop != null &&
          snapshot.fxRateUsdCop!.isFinite &&
          snapshot.fxRateUsdCop! > 0) {
        fxRate = snapshot.fxRateUsdCop!;
      }
      if (spaces.isNotEmpty && !spaces.containsKey(curSpaceId)) {
        curSpaceId = spaces.keys.first;
      }

      final resProf = snapshot.profile;
      if (resProf != null) {
        displayName = resProf['display_name']?.toString();
        avatarUrl = resProf['avatar']?.toString();
        final dbToken = resProf['webhook_token']?.toString();
        if (dbToken != null && dbToken.isNotEmpty) {
          webhookToken = dbToken;
          try {
            final prefs = await SharedPreferences.getInstance();
            final uid = session?.user.id;
            if (epoch != _epoch || uid == null) return false;
            await prefs.setString('gv_webhook_token_$uid', webhookToken);
          } catch (_) {}
        } else if (_cloud is SupabaseCloudAdapter) {
          await pushProfile();
        }
      } else {
        await pushProfile();
      }

      if (epoch != _epoch) return false;
      cloudSynced = true;
      if (_pendingOps.isEmpty) {
        syncError = null;
      }
      lastSyncedAt = DateTime.now();
      await _saveLocalCache();
      return _pendingOps.isEmpty;
    } catch (e) {
      if (epoch == _epoch) syncError = _formatSyncFailure(e, action: 'sincronizar tus datos');
      return false;
    } finally {
      if (epoch == _epoch) {
        loadingCloud = false;
        notifyListeners();
      }
    }
  }

  Future<void> pushProfile() async {
    if (session == null) return;
    final row = {
      'user_id': session!.user.id,
      'display_name': displayName ?? userDisplayName,
      'avatar': avatarUrl,
      'webhook_token': webhookToken,
      'default_space_id': spaces.isNotEmpty ? curSpace.id : 'space_main',
      'updated_at': DateTime.now().toIso8601String(),
    };
    await _write('upsert_profile', 'profile', row);
  }

  String get userDisplayName {
    if (displayName != null && displayName!.trim().isNotEmpty) return displayName!.trim();
    final meta = session?.user.userMetadata;
    final fullName = meta?['full_name']?.toString() ?? meta?['name']?.toString();
    if (fullName != null && fullName.trim().isNotEmpty) return fullName.trim();
    final email = session?.user.email ?? 'Usuario';
    return email.split('@').first;
  }

  Future<void> updateDisplayName(String newName) async {
    displayName = newName.trim();
    notifyListeners();
    await pushProfile();
  }

  Future<void> createSpaceFromOnboarding(String tpl) async {
    final sp = SpaceModel.fromTemplate(tpl, first: spaces.isEmpty);
    spaces[sp.id] = sp;
    curSpaceId = sp.id;
    final epoch = _epoch;
    await pushSpaceFull(sp);
    if (epoch == _epoch) await pushProfile();
  }

  Future<void> createNewSpace(String name, String emoji) async {
    final sp = SpaceModel.fromTemplate('complete', customName: name, first: false);
    sp.emoji = emoji.isNotEmpty ? emoji : '💼';
    spaces[sp.id] = sp;
    curSpaceId = sp.id;
    final epoch = _epoch;
    await pushSpaceFull(sp);
    if (epoch == _epoch) await pushProfile();
  }

  Future<void> switchSpace(String id) async {
    if (!spaces.containsKey(id)) return;
    curSpaceId = id;
    _selectedYm = null;
    await _saveLocalCache();
    notifyListeners();
    await pushProfile();
  }

  Future<void> pushSpace(SpaceModel sp) async {
    notifyListeners();
    final cache = _saveLocalCache();
    if (session == null) return;
    final row = sp.toRow();
    row['user_id'] = session!.user.id;
    row['updated_at'] = DateTime.now().toIso8601String();
    await _write('upsert_space', sp.id, row);
    await cache;
  }

  Future<void> pushSpaceFull(SpaceModel sp) async {
    final epoch = _epoch;
    await pushSpace(sp);
    for (final g in sp.goals) {
      if (epoch != _epoch) return;
      await pushGoal(g, sp.id);
    }
  }

  Future<void> pushGoal(GoalItem g, String spaceId) async {
    notifyListeners();
    final cache = _saveLocalCache();
    if (session == null) return;
    final row = {
      'id': g.id,
      'user_id': session!.user.id,
      'space_id': spaceId,
      'name': g.name,
      'target': g.target,
      'achieved_at': g.achievedAt,
      'updated_at': DateTime.now().toIso8601String(),
    };
    await _write('upsert_goal', g.id, row);
    await cache;
  }

  Future<void> deleteGoal(String goalId) async {
    curSpace.goals.removeWhere((g) => g.id == goalId);
    notifyListeners();
    final cache = _saveLocalCache();
    if (session == null) return;
    await _write('delete_goal', goalId, const {});
    await cache;
  }

  // Mirror the API for immediate feedback while offline. A later bootstrap
  // replaces these estimates with the authoritative account snapshots.
  void _applyLocalBalance(MovementModel mv, int sign) {
    if (mv.status != 'paid' || mv.isSpecializedType || mv.account == null) return;
    final name = normText(mv.account!);
    double cents(double amount) => (amount * 100).round() / 100;
    double amountIn(String currency) {
      if (currency != 'USD') return mv.amount.toDouble();
      final fx = mv.fx;
      if (fx != null && fx.ccy == 'USD') return fx.amount;
      final savedRate = mv.accountRate ?? fx?.rate;
      final rate = savedRate != null && savedRate.isFinite && savedRate > 0 ? savedRate : fxRate;
      if (sign > 0) mv.accountRate = rate;
      return cents(mv.amount / rate);
    }

    if (mv.paymentMethod == 'credit_card') {
      if (mv.type != 'expense') return;
      final i = creditCards.indexWhere((c) => c.spaceId == mv.space && normText(c.name) == name);
      if (i < 0) return;
      final card = creditCards[i];
      creditCards[i] = CreditCardItem.fromJson({
        ...card.toJson(),
        'current_balance': max(0, cents(card.currentBalance + sign * amountIn(card.currency))),
      });
      return;
    }
    final i = accounts.indexWhere((a) => a.spaceId == mv.space && normText(a.name) == name);
    if (i < 0) return;
    final account = accounts[i];
    final direction = mv.type == 'income' ? 1 : -1;
    accounts[i] = AccountItem.fromJson({
      ...account.toJson(),
      'balance': cents(account.balance + sign * direction * amountIn(account.currency)),
      'balance_as_of': mv.date,
    });
  }

  Future<void> saveMovement(MovementModel mv, {bool saveAsFrequent = false, int? freqDay}) async {
    final epoch = _epoch;
    final idx = movements.indexWhere((x) => x.id == mv.id);
    if (idx >= 0) {
      final old = movements[idx];
      if (mv.account == old.account && mv.date == old.date && mv.fx == null) {
        mv.accountRate ??= old.accountRate;
      }
      _applyLocalBalance(old, -1);
    }
    _applyLocalBalance(mv, 1);
    if (idx >= 0) {
      if (mv.autoBank != null) mv.autoReviewed = true;
      movements[idx] = mv;
    } else {
      movements.add(mv);
      if (saveAsFrequent && mv.type == 'expense' && mv.desc.isNotEmpty) {
        final exists = curSpace.frequents.any((f) => normText(f.desc) == normText(mv.desc));
        if (!exists) {
          curSpace.frequents.add(
            FrequentItem(
              id: genId('fq'),
              desc: mv.desc,
              category: mv.category ?? 'Otros',
              amount: mv.amount,
              account: mv.account ?? curSpace.accounts.first,
              day: freqDay,
              startYm: freqDay != null ? currentYm() : null,
            ),
          );
          await pushSpace(curSpace);
          if (epoch != _epoch) return;
        }
      }
    }
    notifyListeners();
    final cache = _saveLocalCache();
    if (session == null) return;
    final row = mv.toRow();
    row['user_id'] = session!.user.id;
    row['updated_at'] = DateTime.now().toIso8601String();
    await _write('upsert_movement', mv.id, row);
    await cache;
  }

  Future<void> deleteMovement(String id) async {
    final idx = movements.indexWhere((x) => x.id == id);
    if (idx < 0) return;
    lastDeletedMovement = movements.removeAt(idx);
    _applyLocalBalance(lastDeletedMovement!, -1);
    notifyListeners();
    final cache = _saveLocalCache();
    if (session == null) return;
    await _write('delete_movement', id, const {});
    await cache;
  }

  Future<void> undoDeleteMovement() async {
    final mv = lastDeletedMovement;
    if (mv == null) return;
    lastDeletedMovement = null;
    await saveMovement(mv);
  }

  Future<void> confirmAutoBank(String id) async {
    final idx = movements.indexWhere((x) => x.id == id);
    if (idx < 0) return;
    movements[idx].autoReviewed = true;
    await saveMovement(movements[idx]);
  }

  Future<void> confirmAllAutoBank() async {
    for (final m in unreviewedBankMovements) {
      m.autoReviewed = true;
      await saveMovement(m);
    }
  }

  Future<MovementModel?> ingestBankNotification({
    required String rawText,
    String rawTitle = '',
    String rawApp = '',
  }) async {
    if (session == null || !androidListenerToggleOn || spaces.isEmpty) return null;
    final epoch = _epoch;
    final parsed = BankNotificationParser.parse(
      rawText: rawText,
      rawTitle: rawTitle,
      rawApp: rawApp,
      space: curSpace,
      fxRate: fxRate,
    );
    if (!parsed.ok) return null;

    final today = todayIso();
    final dup = spaceMovements.where(
      (m) =>
          m.date == today &&
          m.amount == parsed.amount &&
          m.autoRaw != null &&
          m.autoRaw == parsed.raw,
    );
    if (dup.isNotEmpty) return dup.first;

    final mv = MovementModel(
      id: genId('ab'),
      space: curSpace.id,
      date: today,
      type: 'expense',
      desc: parsed.desc,
      amount: parsed.amount,
      category: parsed.category,
      account: parsed.account,
      status: 'paid',
      fx: parsed.fx,
      autoBank: parsed.bank,
      autoRaw: parsed.raw,
      autoReviewed: false,
    );

    if (parsed.accountAdded) {
      await pushSpace(curSpace);
    }
    if (epoch != _epoch) return null;
    await saveMovement(mv);
    return mv;
  }

  MovementModel parseQuickEntry(String text) {
    final sp = curSpace;
    final tokens = text.trim().split(RegExp(r'\s+'));
    final norm = tokens.map(normText).toList();
    final used = List<bool>.filled(tokens.length, false);

    var type = 'expense';
    var amount = 0;
    String? category;
    String? account;
    String? source;
    String? goalId;

    for (var i = 0; i < norm.length; i++) {
      final w = norm[i];
      if (['ingreso', 'pagaron', 'recibi', 'salario', 'sueldo', 'nomina'].contains(w)) {
        type = 'income';
        used[i] = true;
        break;
      }
      if (['ahorro', 'ahorre', 'meta', 'abono'].contains(w)) {
        type = 'saving';
        used[i] = true;
        break;
      }
    }

    for (var i = 0; i < norm.length; i++) {
      if (used[i]) continue;
      final m = RegExp(r'^(\d+(?:[.,]\d+)*)(k|mil|m|millon|millones)?$').firstMatch(norm[i]);
      if (m != null) {
        final rawNum = m.group(1)!.replaceAll('.', '').replaceAll(',', '.');
        var val = double.tryParse(rawNum) ?? 0;
        final suf = m.group(2);
        if (suf == 'k' || suf == 'mil') val *= 1000;
        if (suf == 'm' || suf == 'millon' || suf == 'millones') val *= 1000000;
        if (i + 1 < norm.length && ['mil', 'k'].contains(norm[i + 1])) {
          val *= 1000;
          used[i + 1] = true;
        }
        amount = val.round();
        used[i] = true;
        break;
      }
    }

    for (var i = 0; i < tokens.length; i++) {
      if (used[i] || norm[i].length < 3) continue;
      for (final c in sp.categories) {
        if (normText(c.name).startsWith(norm[i])) {
          category = c.name;
          used[i] = true;
          break;
        }
      }
      if (category != null) break;
    }

    for (var i = 0; i < tokens.length; i++) {
      if (used[i] || norm[i].length < 2) continue;
      for (final a in sp.accounts) {
        if (normText(a).startsWith(norm[i])) {
          account = a;
          used[i] = true;
          break;
        }
      }
      if (account != null) break;
    }

    final stopWords = {
      'en',
      'con',
      'desde',
      'de',
      'a',
      'el',
      'la',
      'los',
      'las',
      'un',
      'una',
      'por',
      'del',
      'mi',
      'me',
      'y',
    };
    final rest = <String>[];
    for (var i = 0; i < tokens.length; i++) {
      if (!used[i] && !stopWords.contains(norm[i])) rest.add(tokens[i]);
    }
    final descStr = rest.join(' ').trim();
    final finalDesc = descStr.isNotEmpty
        ? '${descStr[0].toUpperCase()}${descStr.substring(1)}'
        : (category ?? 'Movimiento');

    return MovementModel(
      id: genId('mv'),
      space: sp.id,
      date: todayIso(),
      type: type,
      desc: finalDesc,
      amount: amount,
      category: category ?? (sp.categories.isNotEmpty ? sp.categories.first.name : 'Otros'),
      account: account ?? (sp.accounts.isNotEmpty ? sp.accounts.first : 'Efectivo'),
      source: source ?? (sp.sources.isNotEmpty ? sp.sources.first : 'Salario'),
      goalId: goalId ?? (sp.goals.isNotEmpty ? sp.goals.first.id : null),
    );
  }

  // ── Per-user API Keys (managed through goldvault-api with Supabase JWT) ───

  static String get apiDocsUrl => '$apiBaseUrl/docs';

  List<ApiKeyItem> apiKeys = [];
  bool loadingApiKeys = false;
  String? apiKeysError;

  Map<String, String> _apiAuthHeaders() {
    final token = session?.accessToken;
    if (token == null || token.isEmpty) {
      throw StateError('Sesión no autenticada.');
    }
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
  }

  Future<void> loadApiKeys() async {
    if (session == null) return;
    final epoch = _epoch;
    loadingApiKeys = true;
    apiKeysError = null;
    notifyListeners();
    try {
      final res = await http
          .get(Uri.parse('$apiBaseUrl/api/v1/api-keys'), headers: _apiAuthHeaders())
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode >= 400 || data['ok'] == false) {
        throw Exception(data['error'] ?? 'Error (${res.statusCode})');
      }
      if (epoch != _epoch) return;
      apiKeys = (data['api_keys'] as List? ?? [])
          .map((e) => ApiKeyItem.fromRow(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      if (epoch == _epoch) apiKeysError = 'No se pudieron cargar las claves de API.';
    } finally {
      if (epoch == _epoch) {
        loadingApiKeys = false;
        notifyListeners();
      }
    }
  }

  /// Creates a new per-user API key server-side via goldvault-api. Returns plaintext secret ONCE.
  Future<String?> createApiKey({required String name, int? expiresInDays}) async {
    if (session == null) return null;
    final cleanName = name.trim().isEmpty ? 'Agente IA' : name.trim();
    final res = await http
        .post(
          Uri.parse('$apiBaseUrl/api/v1/api-keys'),
          headers: _apiAuthHeaders(),
          body: jsonEncode({
            'name': cleanName,
            if (expiresInDays != null && expiresInDays > 0) 'expires_in_days': expiresInDays,
          }),
        )
        .timeout(const Duration(seconds: 10));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || data['ok'] == false) {
      throw Exception(data['error'] ?? 'Error (${res.statusCode})');
    }
    await loadApiKeys();
    return data['secret']?.toString();
  }

  /// Atomically rotates an existing API key server-side via goldvault-api.
  Future<String?> rotateApiKey(String keyId) async {
    if (session == null) return null;
    final id = Uri.encodeComponent(keyId);
    final res = await http
        .post(Uri.parse('$apiBaseUrl/api/v1/api-keys/$id/rotate'), headers: _apiAuthHeaders())
        .timeout(const Duration(seconds: 10));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || data['ok'] == false) {
      throw Exception(data['error'] ?? 'Error (${res.statusCode})');
    }
    await loadApiKeys();
    return data['secret']?.toString();
  }

  Future<void> revokeApiKey(String keyId) async {
    if (session == null) return;
    final id = Uri.encodeComponent(keyId);
    final res = await http
        .post(Uri.parse('$apiBaseUrl/api/v1/api-keys/$id/revoke'), headers: _apiAuthHeaders())
        .timeout(const Duration(seconds: 10));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || data['ok'] == false) {
      throw Exception(data['error'] ?? 'Error (${res.statusCode})');
    }
    await loadApiKeys();
  }

  Future<void> deleteApiKey(String keyId) async {
    if (session == null) return;
    final id = Uri.encodeComponent(keyId);
    final res = await http
        .delete(Uri.parse('$apiBaseUrl/api/v1/api-keys/$id'), headers: _apiAuthHeaders())
        .timeout(const Duration(seconds: 10));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || data['ok'] == false) {
      throw Exception(data['error'] ?? 'Error (${res.statusCode})');
    }
    await loadApiKeys();
  }

  /// Creates a new bank, savings, pocket, wallet, or cash account via goldvault-api.
  Future<AccountItem?> createAccount({
    required String name,
    required String type,
    String currency = 'COP',
    double balance = 0.0,
    double? annualRate,
    String? spaceId,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw ArgumentError('El nombre de la cuenta es obligatorio.');
    }
    final targetSpaceId = spaceId ?? curSpace.id;
    if (session == null) {
      final local = AccountItem(
        id: 'acc_${normText(cleanName).replaceAll(RegExp(r'[^a-z0-9]+'), '_')}',
        spaceId: targetSpaceId,
        name: cleanName,
        type: type,
        currency: currency.toUpperCase(),
        balance: balance,
        annualRate: annualRate,
        balanceAsOf: todayIso(),
      );
      accounts = [...accounts.where((a) => a.id != local.id), local];
      final sp = spaces[targetSpaceId];
      if (sp != null && !sp.accounts.any((n) => normText(n) == normText(cleanName))) {
        sp.accounts.add(cleanName);
      }
      notifyListeners();
      return local;
    }
    final res = await http
        .post(
          Uri.parse('$apiBaseUrl/api/v1/accounts'),
          headers: _apiAuthHeaders(),
          body: jsonEncode({
            'space_id': targetSpaceId,
            'name': cleanName,
            'type': type,
            'currency': currency.toUpperCase(),
            'balance': balance,
            'annual_rate': ?annualRate,
          }),
        )
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || data['ok'] == false) {
      throw Exception(data['error'] ?? 'Error (${res.statusCode})');
    }
    await syncAll();
    final raw = data['account'];
    return raw is Map ? AccountItem.fromJson(Map<String, dynamic>.from(raw)) : null;
  }

  /// Updates an account or pocket (name, type, balance, currency, annual_rate) via goldvault-api.
  Future<void> updateAccount({
    required String accountId,
    String? name,
    String? type,
    double? balance,
    String? currency,
    double? annualRate,
    bool clearAnnualRate = false,
    String? spaceId,
  }) async {
    if (session == null) return;
    final body = <String, dynamic>{
      'space_id': ?spaceId,
      'name': ?name,
      'type': ?type,
      'balance': ?balance,
      'currency': ?currency,
      if (clearAnnualRate) 'annual_rate': null else 'annual_rate': ?annualRate,
    };
    if (body.isEmpty) return;
    final id = Uri.encodeComponent(accountId);
    final res = await http
        .patch(
          Uri.parse('$apiBaseUrl/api/v1/accounts/$id'),
          headers: _apiAuthHeaders(),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || data['ok'] == false) {
      throw Exception(data['error'] ?? 'Error (${res.statusCode})');
    }
    await syncAll();
  }

  /// Updates loan metadata (balance, cuota, term_months, annual_rate, payment_day, account, etc.) via goldvault-api.
  Future<void> updateLoan({
    required String loanId,
    double? balance,
    double? cuota,
    int? termMonths,
    double? annualRate,
    int? paymentDay,
    String? account,
    String? firstDueDate,
    String? notes,
  }) async {
    if (session == null) return;
    final body = <String, dynamic>{
      'balance': ?balance,
      'cuota': ?cuota,
      'term_months': ?termMonths,
      'annual_rate': ?annualRate,
      'payment_day': ?paymentDay,
      'account': ?account,
      'first_due_date': ?firstDueDate,
      'notes': ?notes,
    };
    if (body.isEmpty) return;
    final id = Uri.encodeComponent(loanId);
    final res = await http
        .patch(
          Uri.parse('$apiBaseUrl/api/v1/loans/$id'),
          headers: _apiAuthHeaders(),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || data['ok'] == false) {
      throw Exception(data['error'] ?? 'Error (${res.statusCode})');
    }
    await syncAll();
  }

  /// Updates credit card metadata (limit, cut_day, due_day, minimum_payment, annual_rate) via goldvault-api.
  Future<void> updateCreditCard({
    required String cardId,
    double? limit,
    int? cutDay,
    int? dueDay,
    double? minimumPayment,
    double? annualRate,
  }) async {
    if (session == null) return;
    final body = <String, dynamic>{
      'limit': ?limit,
      'cut_day': ?cutDay,
      'due_day': ?dueDay,
      'minimum_payment': ?minimumPayment,
      'annual_rate': ?annualRate,
    };
    if (body.isEmpty) return;
    final id = Uri.encodeComponent(cardId);
    final res = await http
        .patch(
          Uri.parse('$apiBaseUrl/api/v1/credit-cards/$id'),
          headers: _apiAuthHeaders(),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400 || data['ok'] == false) {
      throw Exception(data['error'] ?? 'Error (${res.statusCode})');
    }
    await syncAll();
  }
}
