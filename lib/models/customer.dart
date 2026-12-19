class Customer {
  const Customer({
    required this.id,
    required this.name,
    this.phone,
    this.createdAt,
  });

  final String id;
  final String name;
  final String? phone;

  /// When the customer was added, used for the monthly report.
  final DateTime? createdAt;

  Customer copyWith({String? name, String? phone}) {
    return Customer(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      createdAt: createdAt,
    );
  }

  String get initials {
    final List<String> parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }
}
