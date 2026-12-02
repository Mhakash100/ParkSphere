class VehicleModel {
  final int id;
  final int userId;
  final String plateNumber;
  final String vehicleType;
  final String model;
  final String color;

  const VehicleModel({
    required this.id,
    required this.userId,
    required this.plateNumber,
    required this.vehicleType,
    required this.model,
    required this.color,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    return VehicleModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      userId: int.tryParse(json['userId']?.toString() ?? '') ?? 0,
      plateNumber: (json['plateNumber'] ?? '').toString(),
      vehicleType: (json['vehicleType'] ?? 'CAR').toString().toUpperCase(),
      model: (json['model'] ?? '').toString(),
      color: (json['color'] ?? '').toString(),
    );
  }
}
