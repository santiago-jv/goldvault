/// Non-web stub for browser Web Push APIs.
class WebPushSubscriptionData {
  final String endpoint;
  final String p256dh;
  final String auth;

  const WebPushSubscriptionData({required this.endpoint, required this.p256dh, required this.auth});
}

class WebPushBridge {
  static bool get isSupported => false;
  static bool get isIosNonStandalone => false;

  static Future<WebPushSubscriptionData?> getExistingSubscription() async => null;
  static Future<WebPushSubscriptionData?> subscribe(String vapidPublicKey) async => null;
  static Future<String?> unsubscribe() async => null;
}
