class BookingModel {
  final int id;
  final int companyId;
  final int? locationId;
  final int slotId;
  final int? customerId;
  final String vehicleNumber;
  final String vehicleType;
  final String bookingType;
  final int expectedDurationMinutes;
  final int? actualDurationMinutes;
  final int? overtimeMinutes;
  final String? entryTime;
  final String? expectedExitTime;
  final String? exitTime;
  final double perMinuteRate;
  final double hourlyRate;
  final double baseAmount;
  final double expectedAmount;
  final double overtimeCharge;
  final double discountPercent;
  final double discountAmount;
  final double finalAmount;
  final String status;
  final String paymentStatus;
  final String? paymentMethod;
  final String? transactionRef;
  final String refundStatus;
  final String? refundReason;
  final double refundAmount;

  const BookingModel({
    required this.id,
    required this.companyId,
    this.locationId,
    required this.slotId,
    this.customerId,
    required this.vehicleNumber,
    required this.vehicleType,
    required this.bookingType,
    required this.expectedDurationMinutes,
    this.actualDurationMinutes,
    this.overtimeMinutes,
    this.entryTime,
    this.expectedExitTime,
    this.exitTime,
    required this.perMinuteRate,
    required this.hourlyRate,
    required this.baseAmount,
    required this.expectedAmount,
    required this.overtimeCharge,
    required this.discountPercent,
    required this.discountAmount,
    required this.finalAmount,
    required this.status,
    required this.paymentStatus,
    this.paymentMethod,
    this.transactionRef,
    required this.refundStatus,
    this.refundReason,
    required this.refundAmount,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: _toInt(json['id']),
      companyId: _toInt(json['companyId']),
      locationId: json['locationId'] == null ? null : _toInt(json['locationId']),
      slotId: _toInt(json['slotId']),
      customerId: json['customerId'] == null ? null : _toInt(json['customerId']),
      vehicleNumber: (json['vehicleNumber'] ?? 'N/A').toString(),
      vehicleType: (json['vehicleType'] ?? 'CAR').toString().toUpperCase(),
      bookingType: (json['bookingType'] ?? 'INSTANT').toString().toUpperCase(),
      expectedDurationMinutes: _toInt(json['expectedDurationMinutes'], fallback: 60),
      actualDurationMinutes: json['actualDurationMinutes'] == null ? null : _toInt(json['actualDurationMinutes']),
      overtimeMinutes: json['overtimeMinutes'] == null ? null : _toInt(json['overtimeMinutes']),
      entryTime: json['entryTime']?.toString(),
      expectedExitTime: json['expectedExitTime']?.toString(),
      exitTime: json['exitTime']?.toString(),
      perMinuteRate: _toDouble(json['perMinuteRate']),
      hourlyRate: _toDouble(json['hourlyRate']),
      baseAmount: _toDouble(json['baseAmount']),
      expectedAmount: _toDouble(json['expectedAmount']),
      overtimeCharge: _toDouble(json['overtimeCharge']),
      discountPercent: _toDouble(json['discountPercent']),
      discountAmount: _toDouble(json['discountAmount']),
      finalAmount: _toDouble(json['finalAmount']),
      status: (json['status'] ?? 'ACTIVE').toString().toUpperCase(),
      paymentStatus: (json['paymentStatus'] ?? 'PENDING').toString().toUpperCase(),
      paymentMethod: json['paymentMethod']?.toString(),
      transactionRef: json['transactionRef']?.toString(),
      refundStatus: (json['refundStatus'] ?? 'NONE').toString().toUpperCase(),
      refundReason: json['refundReason']?.toString(),
      refundAmount: _toDouble(json['refundAmount']),
    );
  }

  bool get isLive => status == 'ACTIVE' || status == 'OVERDUE' || status == 'PRE_BOOKED';
  bool get isPaid => paymentStatus == 'VERIFIED' || paymentStatus == 'PAID';

  static int _toInt(dynamic v, {int fallback = 0}) =>
      v == null ? fallback : (int.tryParse(v.toString()) ?? fallback);

  static double _toDouble(dynamic v, {double fallback = 0.0}) =>
      v == null ? fallback : (double.tryParse(v.toString()) ?? fallback);
}
