class PaymentTransactionModel {
  final int id;
  final String transactionId;
  final int userId;
  final int? companyId;
  final int? bookingId;
  final int? subscriptionId;
  final String paymentType;
  final double originalAmount;
  final double discountAmount;
  final double finalAmount;
  final double platformCommission;
  final double companyNetAmount;
  final String paymentMethod;
  final String status;
  final bool verified;
  final String? paidAt;

  const PaymentTransactionModel({
    required this.id,
    required this.transactionId,
    required this.userId,
    this.companyId,
    this.bookingId,
    this.subscriptionId,
    required this.paymentType,
    required this.originalAmount,
    required this.discountAmount,
    required this.finalAmount,
    required this.platformCommission,
    required this.companyNetAmount,
    required this.paymentMethod,
    required this.status,
    required this.verified,
    this.paidAt,
  });

  factory PaymentTransactionModel.fromJson(Map<String, dynamic> json) {
    return PaymentTransactionModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      transactionId: (json['transactionId'] ?? 'N/A').toString(),
      userId: int.tryParse(json['userId']?.toString() ?? '') ?? 0,
      companyId: json['companyId'] == null ? null : int.tryParse(json['companyId'].toString()),
      bookingId: json['bookingId'] == null ? null : int.tryParse(json['bookingId'].toString()),
      subscriptionId: json['subscriptionId'] == null ? null : int.tryParse(json['subscriptionId'].toString()),
      paymentType: (json['paymentType'] ?? 'PARKING_FEE').toString().toUpperCase(),
      originalAmount: _toDouble(json['originalAmount']),
      discountAmount: _toDouble(json['discountAmount']),
      finalAmount: _toDouble(json['finalAmount']),
      platformCommission: _toDouble(json['platformCommission']),
      companyNetAmount: _toDouble(json['companyNetAmount']),
      paymentMethod: (json['paymentMethod'] ?? 'CASHLESS').toString(),
      status: (json['status'] ?? 'VERIFIED').toString().toUpperCase(),
      verified: json['verified'] == true,
      paidAt: json['paidAt']?.toString(),
    );
  }

  static double _toDouble(dynamic v) =>
      v == null ? 0.0 : (double.tryParse(v.toString()) ?? 0.0);
}
