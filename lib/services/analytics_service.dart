import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Strongly-typed product analytics events matching the GoldVault growth taxonomy.
enum AnalyticsEvent {
  appOpened('app_opened'),
  authGoogleStarted('auth_google_started'),
  authGoogleCompleted('auth_google_completed'),
  onboardingCompleted('onboarding_completed'),
  movementCreated('movement_created'),
  accountCreated('account_created'),
  cycleStartDayChanged('cycle_start_day_changed'),
  heroKpiDrilledDown('hero_kpi_drilled_down'),
  apiKeyCreated('api_key_created'),
  bankListenerEnabled('bank_listener_enabled'),
  goalCreated('goal_created'),
  recapShared('recap_shared'),
  feedbackSubmitted('feedback_submitted'),
  emailDigestToggled('email_digest_toggled'),
  clientError('client_error');

  final String wireName;
  const AnalyticsEvent(this.wireName);
}

/// Lightweight, cross-platform PostHog HTTP analytics & error-tracking service.
///
/// Zero native plugin overhead; completely silent no-op when `POSTHOG_API_KEY`
/// is not supplied via `--dart-define=POSTHOG_API_KEY=...`.
class AnalyticsService {
  static const String _defaultHost = 'https://us.i.posthog.com';
  static const String _envApiKey = String.fromEnvironment('POSTHOG_API_KEY');
  static const String _envHost = String.fromEnvironment('POSTHOG_HOST', defaultValue: _defaultHost);
  static const String appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '2.5.0');

  static final AnalyticsService instance = AnalyticsService();

  final String apiKey;
  final String host;
  final http.Client? httpClient;

  String _distinctId;
  bool _identified = false;

  AnalyticsService({String? apiKey, String? host, this.httpClient})
    : apiKey = (apiKey ?? _envApiKey).trim(),
      host = ((host ?? _envHost).trim().isEmpty ? _defaultHost : (host ?? _envHost).trim())
          .replaceAll(RegExp(r'/+$'), ''),
      _distinctId = _generateAnonId();

  bool get isEnabled => apiKey.isNotEmpty;
  String get distinctId => _distinctId;

  static String _generateAnonId() {
    final rng = Random();
    final hex = List.generate(16, (_) => rng.nextInt(16).toRadixString(16)).join();
    return 'anon_$hex';
  }

  static String get platformName {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      TargetPlatform.macOS => 'macos',
      TargetPlatform.windows => 'windows',
      TargetPlatform.linux => 'linux',
      TargetPlatform.fuchsia => 'fuchsia',
    };
  }

  void identify(String userId, {Map<String, Object?> properties = const {}}) {
    final clean = userId.trim();
    if (clean.isEmpty) return;
    final previousAnon = _identified ? null : _distinctId;
    _distinctId = clean;
    _identified = true;
    if (!isEnabled) return;
    unawaited(
      _postCapture(r'$identify', {
        r'$anon_distinct_id': ?previousAnon,
        r'$set': {'platform': platformName, 'app_version': appVersion, ...properties},
      }),
    );
  }

  void reset() {
    _distinctId = _generateAnonId();
    _identified = false;
  }

  void track(AnalyticsEvent event, {Map<String, Object?> properties = const {}}) {
    if (!isEnabled) return;
    unawaited(_postCapture(event.wireName, properties));
  }

  void captureError(Object error, StackTrace? stack, {String? screen}) {
    if (!isEnabled) return;
    final msg = error.toString();
    final truncatedMsg = msg.length > 500 ? msg.substring(0, 500) : msg;
    final stackStr = stack?.toString() ?? '';
    final truncatedStack = stackStr.length > 1200 ? stackStr.substring(0, 1200) : stackStr;
    unawaited(
      _postCapture(r'$exception', {
        r'$exception_type': error.runtimeType.toString(),
        r'$exception_message': truncatedMsg,
        if (truncatedStack.isNotEmpty) 'stack': truncatedStack,
        'screen': ?screen,
      }),
    );
    unawaited(
      _postCapture(AnalyticsEvent.clientError.wireName, {
        'error_type': error.runtimeType.toString(),
        'message': truncatedMsg,
        'screen': ?screen,
      }),
    );
  }

  Future<void> _postCapture(String eventName, Map<String, Object?> properties) async {
    final client = httpClient ?? http.Client();
    try {
      final payload = <String, Object?>{
        'api_key': apiKey,
        'event': eventName,
        'distinct_id': _distinctId,
        'properties': <String, Object?>{
          'platform': platformName,
          'app_version': appVersion,
          'is_web': kIsWeb,
          ...properties,
        },
        'timestamp': DateTime.now().toUtc().toIso8601String(),
      };
      await client
          .post(
            Uri.parse('$host/capture/'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      // Analytics must never interrupt user flows.
    } finally {
      if (httpClient == null) {
        client.close();
      }
    }
  }
}
