import 'package:cloud_firestore/cloud_firestore.dart';

class ScoutTransaction {
  final String id;
  final String type; // 'entrata' | 'uscita'
  final double amount;
  final String category;
  final String date; // 'YYYY-MM-DD'
  final String scoutYear; // es. '2026/2027'
  final String note;
  final DateTime? createdAt;
  final String? createdBy;

  const ScoutTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.category,
    required this.date,
    required this.scoutYear,
    required this.note,
    this.createdAt,
    this.createdBy,
  });

  bool get isIncome => type == 'entrata';

  String get monthKey => date.length >= 7 ? date.substring(0, 7) : '';

  factory ScoutTransaction.fromFirestore(DocumentSnapshot<Object?> doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};
    final rawDate = (data['date'] as String?) ?? '';
    final rawYear = (data['scoutYear'] as String?) ?? '';
    final rawTs = data['createdAt'];

    return ScoutTransaction(
      id: doc.id,
      type: (data['type'] as String?) ?? 'uscita',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      category: (data['category'] as String?) ?? 'Altro',
      date: rawDate,
      scoutYear: rawYear.isNotEmpty ? rawYear : _scoutYearFromIso(rawDate),
      note: (data['note'] as String?) ?? '',
      createdAt: rawTs is Timestamp ? rawTs.toDate() : null,
      createdBy: data['createdBy'] as String?,
    );
  }

  Map<String, dynamic> toFirestore({
    required bool isNew,
    String? authorEmail,
  }) {
    final map = <String, dynamic>{
      'type': type,
      'amount': amount,
      'category': category,
      'date': date,
      'scoutYear': scoutYear.isNotEmpty ? scoutYear : _scoutYearFromIso(date),
      'note': note,
    };

    if (isNew) {
      map['createdAt'] = FieldValue.serverTimestamp();
      map['createdBy'] = authorEmail ?? 'economo';
    }
    return map;
  }

  static String _scoutYearFromIso(String isoDate) {
    final parts = isoDate.split('-');
    if (parts.length < 2) {
      final now = DateTime.now();
      return now.month >= 9
          ? '${now.year}/${now.year + 1}'
          : '${now.year - 1}/${now.year}';
    }
    final year = int.tryParse(parts[0]) ?? DateTime.now().year;
    final month = int.tryParse(parts[1]) ?? DateTime.now().month;
    return month >= 9 ? '$year/${year + 1}' : '${year - 1}/$year';
  }
}
