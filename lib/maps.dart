import 'models.dart';
import 'search.dart';

Uri _mapsSearch(String query) => Uri(
  scheme: 'https',
  host: 'www.google.com',
  path: '/maps/search/',
  query: 'api=1&query=${Uri.encodeComponent(query)}',
);

Uri dishMapsUrl(String keyword, DiningArea area) =>
    _mapsSearch('${cravingPhrase(keyword, area)} in ${area.mapsLocation}');

Uri placeMapsUrl(Place place, {String? dish}) {
  final area = DiningArea.fromText(place.area)?.mapsLocation ?? place.area;
  if (place.sample) {
    final keyword = normalizeKeyword(
      dish ?? place.menu.firstOrNull?.name ?? place.name,
    );
    return _mapsSearch('$keyword in $area');
  }
  final name = tidy('${place.name} ${place.branch}');
  return validatedMapsLink(place.mapsLink ?? '') ??
      _mapsSearch('$name in $area');
}

Uri? validatedMapsLink(String input) {
  final text = input.trim();
  if (RegExp(r'\s').hasMatch(text)) return null;
  final uri = Uri.tryParse(text);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.userInfo.isNotEmpty ||
      uri.port != 443) {
    return null;
  }
  final segments = uri.pathSegments.where((segment) => segment.isNotEmpty);
  switch (uri.host) {
    case 'maps.app.goo.gl':
      return segments.isNotEmpty ? uri : null;
    case 'www.google.com':
    case 'google.com':
    case 'www.google.com.ph':
    case 'google.com.ph':
      return segments.firstOrNull == 'maps' ? uri : null;
    case 'maps.google.com':
    case 'maps.google.com.ph':
      return segments.firstOrNull == 'maps' ||
              (segments.isEmpty && uri.hasQuery)
          ? uri
          : null;
    case 'goo.gl':
      return segments.firstOrNull == 'maps' && segments.length > 1 ? uri : null;
    default:
      return null;
  }
}
