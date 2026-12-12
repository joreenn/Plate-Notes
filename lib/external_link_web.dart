import 'package:web/web.dart' as web;

bool openExternalLink(Uri url) {
  if (url.scheme != 'https' || !web.window.navigator.onLine) return false;
  web.Window? tab;
  try {
    tab = web.window.open('about:blank', '_blank');
    if (tab == null) return false;
    tab.opener = null;
    tab.location.replace(url.toString());
    return true;
  } catch (_) {
    tab?.close();
    return false;
  }
}
