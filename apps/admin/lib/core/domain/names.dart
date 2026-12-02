/// The names map of a record from its Arabic and English names (both
/// already trimmed; English only when given).
Map<String, String> namesFrom(String arabic, String english) => {
  'ar': arabic,
  if (english.isNotEmpty) 'en': english,
};

/// A record's Arabic name, else its default name.
String arabicName(String name, Map<String, String> names) =>
    names['ar'] ?? name;
