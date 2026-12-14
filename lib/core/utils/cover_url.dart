/// Upgrades a Google Books cover URL to the largest clean jacket image.
///
/// The API returns tiny `zoom=1` thumbnails (~128px) with an ugly
/// `edge=curl` page-curl effect baked in — that is why old Arabic scans
/// looked like dark blank rectangles on the shelf. `zoom=3` serves a
/// ~575px jacket and dropping `edge` removes the curl. Non-Google URLs
/// only get the cleartext http→https upgrade Android requires.
String? upgradeCoverUrl(String? raw) {
  final trimmed = raw?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  final https = trimmed.startsWith('http://')
      ? 'https://${trimmed.substring(7)}'
      : trimmed;
  final uri = Uri.tryParse(https);
  if (uri == null || !uri.host.contains('books.google')) return https;
  final params = Map<String, String>.from(uri.queryParameters)
    ..remove('edge')
    ..['zoom'] = '3';
  return uri.replace(queryParameters: params).toString();
}
