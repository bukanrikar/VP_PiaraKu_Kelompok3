class WalletTransaction {
  final int hour;
  final int amount;
  final String description;

  const WalletTransaction({
    required this.hour,
    required this.amount,
    required this.description,
  });

  WalletTransaction copyWith({int? hour, int? amount, String? description}) {
    return WalletTransaction(
      hour: hour ?? this.hour,
      amount: amount ?? this.amount,
      description: description ?? this.description,
    );
  }

  Map<String, dynamic> toJson() => {
    'hour': hour,
    'amount': amount,
    'description': description,
  };

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      hour: json['hour'] as int,
      amount: json['amount'] as int,
      description: json['description'] as String,
    );
  }
}
 