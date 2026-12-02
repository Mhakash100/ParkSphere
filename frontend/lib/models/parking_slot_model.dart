class ParkingSlotModel {
  final int id;
  final int companyId;
  final int? locationId;
  final String slotNumber;
  final String floor;
  final String vehicleType;
  final double perMinuteRate;
  final double hourlyRate;
  final double overtimeMultiplier;
  final bool occupied;
  final String status;
  final String? currentVehicleNumber;
  final String? entryTime;
  final String? expectedExitTime;

  const ParkingSlotModel({
    required this.id,
    required this.companyId,
    this.locationId,
    required this.slotNumber,
    required this.floor,
    required this.vehicleType,
    required this.perMinuteRate,
    required this.hourlyRate,
    required this.overtimeMultiplier,
    required this.occupied,
    required this.status,
    this.currentVehicleNumber,
    this.entryTime,
    this.expectedExitTime,
  });

  factory ParkingSlotModel.fromJson(Map<String, dynamic> json) {
    final perMin = _toDouble(json['perMinuteRate']);
    final hr = _toDouble(json['hourlyRate']);
    final rawStatus = (json['status'] ?? (json['occupied'] == true ? 'OCCUPIED' : 'AVAILABLE'))
        .toString()
        .toUpperCase();
    return ParkingSlotModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      companyId: int.tryParse(json['companyId']?.toString() ?? '') ?? 0,
      locationId: json['locationId'] == null ? null : int.tryParse(json['locationId'].toString()),
      slotNumber: (json['slotNumber'] ?? 'N/A').toString(),
      floor: (json['floor'] ?? 'Ground').toString(),
      vehicleType: (json['vehicleType'] ?? 'CAR').toString().toUpperCase(),
      perMinuteRate: perMin,
      hourlyRate: hr > 0 ? hr : perMin * 60,
      overtimeMultiplier: _toDouble(json['overtimeMultiplier'], fallback: 1.5),
      occupied: json['occupied'] == true || rawStatus == 'OCCUPIED',
      status: rawStatus,
      currentVehicleNumber: json['currentVehicleNumber']?.toString(),
      entryTime: json['entryTime']?.toString(),
      expectedExitTime: json['expectedExitTime']?.toString(),
    );
  }

  bool get isAvailable => status == 'AVAILABLE' && !occupied;
  bool get isOccupied => status == 'OCCUPIED' || occupied;
  bool get isReserved => status == 'RESERVED';

  static double _toDouble(dynamic v, {double fallback = 0.0}) =>
      v == null ? fallback : (double.tryParse(v.toString()) ?? fallback);
}
