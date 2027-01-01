/// The detector's damage type in plain words, such as "Front bumper dent".
String damageName(String rawType) {
  final name = rawType
      .toLowerCase()
      .replaceAll('doorouter', 'door outer')
      .replaceAll('quaterpanel', 'quarter panel')
      .replaceAll('-', ' ')
      .trim();
  return name.isEmpty ? 'Unknown' : name[0].toUpperCase() + name.substring(1);
}

/// What an Appraiser has to decide about a suggested damage type.
String damageQuestion(String? damageType) {
  final words = damageType?.toLowerCase().trim().split(RegExp('[ -]+')) ?? [];
  return switch (words.lastOrNull) {
    null || '' => 'What damage is this?',
    'dent' => 'Is this a dent?',
    'scratch' => 'Is this a scratch?',
    'crack' => 'Is this a crack?',
    _ => 'Is this damage?',
  };
}

/// The damage types an Appraiser can pick without typing.
const commonDamageTypes = [
  'dent',
  'scratch',
  'crack',
  'paint damage',
  'broken or missing',
];
