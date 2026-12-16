class AbsenceItem {
  final String id;
  final DateTime date;
  final int? classId;
  final String className;
  final String? reason;

  const AbsenceItem({
    required this.id,
    required this.date,
    this.classId,
    required this.className,
    this.reason,
  });

  String get formattedDate {
    final String day = date.day.toString().padLeft(2, '0');
    final String month = date.month.toString().padLeft(2, '0');
    final String year = date.year.toString().padLeft(4, '0');
    return '$day/$month/$year';
  }

  String get sqlDate {
    final String year = date.year.toString().padLeft(4, '0');
    final String month = date.month.toString().padLeft(2, '0');
    final String day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  String get absenceDateLabel => 'Falta del dia\n$formattedDate';

  factory AbsenceItem.fromJson(Map<String, dynamic> json) {
    final dynamic rawDate = json['date'] ??
        json['missDate'] ??
        json['miss_date'] ??
        json['fecha'] ??
        json['absenceDate'];

    DateTime parsedDate = DateTime.now();
    if (rawDate is DateTime) {
      parsedDate = rawDate;
    } else if (rawDate != null) {
      final String dateStr = rawDate.toString().trim();
      final DateTime? dt = DateTime.tryParse(dateStr);
      if (dt != null) {
        parsedDate = dateStr.contains('T') ? dt.toLocal() : dt;
      }
    }

    final dynamic rawClassId = json['classId'] ??
        json['class_id'] ??
        (json['class'] is Map ? json['class']['id'] : null);
    final int? parsedClassId = rawClassId is int
        ? rawClassId
        : int.tryParse((rawClassId ?? '').toString());

    final String rawClassName = (json['className'] ??
        json['class_name'] ??
        (json['class'] is Map
            ? (json['class']['className'] ?? json['class']['name'])
            : null) ??
        json['clase'] ??
        json['subject'] ??
        '')
        .toString()
        .trim();

    final String resolvedClassName = rawClassName.isNotEmpty
        ? rawClassName
        : (parsedClassId != null ? 'Clase $parsedClassId' : 'Clase');

    return AbsenceItem(
      id: (json['id'] ??
          json['absenceId'] ??
          '${parsedClassId ?? 'class'}_${parsedDate.year}-${parsedDate.month}-${parsedDate.day}')
          .toString(),
      date: parsedDate,
      classId: parsedClassId,
      className: resolvedClassName,
      reason: json['reason']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      if (classId != null) 'classId': classId,
      'className': className,
      if (reason != null) 'reason': reason,
    };
  }

  AbsenceItem copyWith({
    String? id,
    DateTime? date,
    int? classId,
    String? className,
    String? reason,
  }) {
    return AbsenceItem(
      id: id ?? this.id,
      date: date ?? this.date,
      classId: classId ?? this.classId,
      className: className ?? this.className,
      reason: reason ?? this.reason,
    );
  }
}