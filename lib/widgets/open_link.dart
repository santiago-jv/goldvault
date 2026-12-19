import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [url] in the browser (new tab on web). If the platform refuses to
/// launch it (popup blocker, no handler, etc.), copies the link to the
/// clipboard and tells the user, so the button never fails silently.
Future<bool> openExternalLink(BuildContext context, String url, {String label = 'enlace'}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  var opened = false;
  try {
    final uri = Uri.parse(url);
    opened = await launchUrl(
      uri,
      mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
      webOnlyWindowName: '_blank',
    );
  } catch (_) {
    opened = false;
  }
  if (!opened) {
    await Clipboard.setData(ClipboardData(text: url));
    messenger?.showSnackBar(
      SnackBar(content: Text('No se pudo abrir el $label. Copiamos el enlace: $url')),
    );
  }
  return opened;
}
