import 'dart:convert';
import 'dart:js_interop';

@JS('gvPushIsSupported')
external bool _gvPushIsSupported();

@JS('gvPushIsIosNonStandalone')
external bool _gvPushIsIosNonStandalone();

@JS('gvPushGetExisting')
external JSPromise<JSString?> _gvPushGetExisting();

@JS('gvPushSubscribe')
external JSPromise<JSString?> _gvPushSubscribe(JSString vapidPublicKey);

@JS('gvPushUnsubscribe')
external JSPromise<JSString?> _gvPushUnsubscribe();

class WebPushSubscriptionData {
  final String endpoint;
  final String p256dh;
  final String auth;

  const WebPushSubscriptionData({required this.endpoint, required this.p256dh, required this.auth});

  static WebPushSubscriptionData? fromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final endpoint = (map['endpoint'] ?? '').toString();
      final p256dh = (map['p256dh'] ?? '').toString();
      final auth = (map['auth'] ?? '').toString();
      if (endpoint.isEmpty || p256dh.isEmpty || auth.isEmpty) return null;
      return WebPushSubscriptionData(endpoint: endpoint, p256dh: p256dh, auth: auth);
    } catch (_) {
      return null;
    }
  }
}

class WebPushBridge {
  static bool get isSupported {
    try {
      return _gvPushIsSupported();
    } catch (_) {
      return false;
    }
  }

  static bool get isIosNonStandalone {
    try {
      return _gvPushIsIosNonStandalone();
    } catch (_) {
      return false;
    }
  }

  static Future<WebPushSubscriptionData?> getExistingSubscription() async {
    try {
      final raw = (await _gvPushGetExisting().toDart)?.toDart;
      return WebPushSubscriptionData.fromJsonString(raw);
    } catch (_) {
      return null;
    }
  }

  static Future<WebPushSubscriptionData?> subscribe(String vapidPublicKey) async {
    final raw = (await _gvPushSubscribe(vapidPublicKey.toJS).toDart)?.toDart;
    return WebPushSubscriptionData.fromJsonString(raw);
  }

  static Future<String?> unsubscribe() async {
    try {
      return (await _gvPushUnsubscribe().toDart)?.toDart;
    } catch (_) {
      return null;
    }
  }
}
