String categoryLabel(String value) =>
    value.toLowerCase() == 'tops' ? 'Top' : value;

String conditionLabel(String value) => switch (value.toLowerCase()) {
  'good' => 'Good',
  'excellent' => 'Excellent',
  'signs_of_wear' => 'Signs of wear',
  _ => value,
};
