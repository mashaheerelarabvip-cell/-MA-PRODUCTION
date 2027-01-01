/// Normalization is for local matching only; the stored/displayed name is never
/// normalized or copied into the public directory stub.
String vipAudienceNameSearchKey(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[\u0640\u064B-\u065F\u0670]'), '')
    .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

bool vipAudienceNameMatches(String name, String query) {
  final term = vipAudienceNameSearchKey(query);
  return term.isEmpty || vipAudienceNameSearchKey(name).contains(term);
}

/// Match the existing audience enrollment limit. Preserve case and diacritics.
String? vipAudienceDisplayName(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty || trimmed.length > 80) return null;
  return trimmed;
}
