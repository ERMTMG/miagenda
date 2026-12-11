class AbsenceItem {
  final String id;
  final DateTime date;
  final String className;
  final String? reason;

  const AbsenceItem({
    required this.id,
    required this.date,
    required this.className,
    this.reason,
  });

  String get formattedDate {
    final String day = date.day.toString().padLeft(2, '0');
    final String month = date.month.toString().padLeft(2, '0');
    final String year = date.year.toString().padLeft(4, '0');
    return '$day/$month/$year';
  }

  String get absenceDateLabel => 'Falta del dia\n$formattedDate';

  factory AbsenceItem.fromJson(Map<String, dynamic> json) {
    final dynamic rawDate = json['date'] ?? json['fecha'] ?? json['absenceDate'];
    DateTime parsedDate = DateTime.now();
    if (rawDate is DateTime) {
      parsedDate = rawDate;
    } else if (rawDate != null) {
      parsedDate = DateTime.tryParse(rawDate.toString()) ?? DateTime.now();
    }

    return AbsenceItem(
      id: (json['id'] ?? json['absenceId'] ?? parsedDate.millisecondsSinceEpoch).toString(),
      date: parsedDate,
      className: (json['className'] ?? json['clase'] ?? json['subject'] ?? 'Clase').toString(),
      reason: json['reason']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'className': className,
      if (reason != null) 'reason': reason,
    };
  }

  AbsenceItem copyWith({
    String? id,
    DateTime? date,
    String? className,
    String? reason,
  }) {
    return AbsenceItem(
      id: id ?? this.id,
      date: date ?? this.date,
      className: className ?? this.className,
      reason: reason ?? this.reason,
    );
  }
}