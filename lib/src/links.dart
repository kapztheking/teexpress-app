import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models.dart';

/// Opens https links in SFSafariViewController (in-app browser) on iOS.
Future<bool> openInApp(String url) async {
  final uri = Uri.parse(url);
  if (await launchUrl(uri, mode: LaunchMode.inAppBrowserView)) return true;
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

Future<void> openExternal(String url) async {
  final uri = Uri.parse(url);
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

Future<void> openCheckout(BuildContext context, Cart cart) async {
  late final String url;
  try {
    url = cartPermalinkFor(cart);
  } on StateError {
    return;
  }
  final opened = await openInApp(url);
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open checkout in the browser')),
    );
  }
}
