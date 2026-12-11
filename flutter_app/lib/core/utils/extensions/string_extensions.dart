extension StringExtensions on String {
  bool get isBlank => trim().isEmpty;

  bool get isNotBlank => trim().isNotEmpty;

  String get capitalize {
    final value = trim();

    if (value.isEmpty) {
      return value;
    }

    return value[0].toUpperCase() + value.substring(1);
  }

  String get capitalizeWords {
    return trim()
        .split(RegExp(r'\s+'))
        .map((word) => word.capitalize)
        .join(' ');
  }

  String get initials {
    final words = trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();

    if (words.isEmpty) {
      return '';
    }

    return words.take(2).map((word) => word[0].toUpperCase()).join();
  }

  int? get toIntOrNull => int.tryParse(trim());

  double? get toDoubleOrNull => double.tryParse(trim());
}
