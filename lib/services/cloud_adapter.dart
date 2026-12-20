import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/enums.dart';

/// Immutable snapshot returned by cloud bootstrap/fetch adapters.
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

/// Persistence port used by [GoldVaultState] to decouple state management from transport.
abstract class GoldVaultCloudAdapter {
  Future<CloudSnapshot> fetchAll();
  Future<void> upsertProfile(Map<String, dynamic> row);
  Future<void> upsertSpace(Map<String, dynamic> row);
  Future<void> deleteSpace(String spaceId, {bool force = false});
  Future<void> upsertGoal(Map<String, dynamic> row);
  Future<void> deleteGoal(String goalId);
  Future<void> upsertMovement(Map<String, dynamic> row);
  Future<void> deleteMovement(String movementId);
}

/// Legacy direct Supabase adapter kept behind `GOLDVAULT_USE_API=false` fallback flag.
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
  Future<void> deleteSpace(String spaceId, {bool force = false}) async {
    await _sb.from('spaces').delete().eq('id', spaceId);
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

/// Primary cloud adapter that routes GoldVault data operations through `goldvault-api`
/// (FastAPI on Vercel) authenticated with the user's Supabase Google OAuth session JWT.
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
  Future<void> deleteSpace(String spaceId, {bool force = false}) async {
    final q = force ? '?force=true' : '';
    final res = await _http
        .delete(_uri('/api/v1/spaces/${Uri.encodeComponent(spaceId)}$q'), headers: _headers())
        .timeout(_httpTimeout);
    if (res.statusCode == 404) return;
    await _decodeOrThrow(res);
  }

  @override
  Future<void> upsertGoal(Map<String, dynamic> row) => _put('goals', row);
  @override
  Future<void> deleteGoal(String goalId) => _delete('goals', goalId);
  @override
  Future<void> upsertMovement(Map<String, dynamic> row) => _put('movements', row);
  @override
  Future<void> deleteMovement(String movementId) => _delete('movements', movementId);
}

/// Durable offline queue operation backed by [PendingSyncKind].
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

  PendingSyncKind get kindEnum => PendingSyncKind.fromWire(kind);
  SyncEntityFamily get familyEnum => kindEnum.family;
  String get entityFamily => familyEnum.wireValue;
  int get flushPriority => kindEnum.flushPriority;

  factory PendingSyncOp.fromJson(Map<String, dynamic> j) => PendingSyncOp(
    kind: (j['kind'] ?? PendingSyncKind.upsertProfile.wireValue).toString(),
    entityId: (j['entityId'] ?? SyncEntityFamily.profile.wireValue).toString(),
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
