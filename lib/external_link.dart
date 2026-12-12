import 'external_link_stub.dart'
    if (dart.library.js_interop) 'external_link_web.dart'
    as platform;

bool openExternalLink(Uri url) => platform.openExternalLink(url);
