import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../design_system/design_system.dart';

/// Opens [url] in the browser (new tab on web). If the platform refuses to
/// launch it (popup blocker, no handler, etc.), copies the link to the
/// clipboard and tells the user, so the button never fails silently.
Future<bool> openExternalLink(BuildContext context, String url, {String label = 'enlace'}) async {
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
    if (context.mounted) {
      showGVToast(
        context,
        'No se pudo abrir el $label. Copiamos el enlace: $url',
        tone: GVToastTone.warning,
      );
    }
  }
  return opened;
}
