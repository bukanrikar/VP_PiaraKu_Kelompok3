/// Immutable wallet transaction record (NFR-ARS-11, FR-TKO-05).
class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.hour,
    required this.amount,
    required this.description,
  });

  final String id;
  final int hour;
  final int amount;
  final String description;

  WalletTransaction copyWith({
    String? id,
    int? hour,
    int? amount,
    String? description,
  }) {
    return WalletTransaction(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      amount: amount ?? this.amount,
      description: description ?? this.description,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'hour': hour,
      'amount': amount,
      'description': description,
    };
  }

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      id: json['id'] as String,
      hour: (json['hour'] as num).toInt(),
      amount: (json['amount'] as num).toInt(),
      description: json['description'] as String,
    );
  }
}
