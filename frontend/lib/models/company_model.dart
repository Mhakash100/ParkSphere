class CompanyModel {
  final int id;
  final String name;
  final String contactPerson;
  final String email;
  final String phone;
  final String address;
  final int carSpaces;
  final int motorcycleSpaces;
  final int suvSpaces;
  final int vanSpaces;
  final int otherSpaces;
  final int totalSpaces;
  final String status;

  const CompanyModel({
    required this.id,
    required this.name,
    required this.contactPerson,
    required this.email,
    required this.phone,
    required this.address,
    required this.carSpaces,
    required this.motorcycleSpaces,
    required this.suvSpaces,
    required this.vanSpaces,
    required this.otherSpaces,
    required this.totalSpaces,
    required this.status,
  });

  factory CompanyModel.fromJson(Map<String, dynamic> json) {
    return CompanyModel(
      id: _toInt(json['id']),
      name: (json['name'] ?? 'Unnamed Company').toString(),
      contactPerson: (json['contactPerson'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      carSpaces: _toInt(json['carSpaces']),
      motorcycleSpaces: _toInt(json['motorcycleSpaces']),
      suvSpaces: _toInt(json['suvSpaces']),
      vanSpaces: _toInt(json['vanSpaces']),
      otherSpaces: _toInt(json['otherSpaces']),
      totalSpaces: _toInt(json['totalSpaces']),
      status: (json['status'] ?? 'PENDING').toString().toUpperCase(),
    );
  }

  static int _toInt(dynamic v) => v == null ? 0 : (int.tryParse(v.toString()) ?? 0);

  bool get isPending => status == 'PENDING';
  bool get isApproved => status == 'APPROVED';
  bool get isRejected => status == 'REJECTED';
  bool get isRemoved => status == 'REMOVED';
}

class ParkingLocationModel {
  final int id;
  final int companyId;
  final String name;
  final String address;
  final String city;
  final String contactNumber;

  const ParkingLocationModel({
    required this.id,
    required this.companyId,
    required this.name,
    required this.address,
    required this.city,
    required this.contactNumber,
  });

  factory ParkingLocationModel.fromJson(Map<String, dynamic> json) {
    return ParkingLocationModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      companyId: int.tryParse(json['companyId']?.toString() ?? '') ?? 0,
      name: (json['name'] ?? 'Main Hub').toString(),
      address: (json['address'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      contactNumber: (json['contactNumber'] ?? '').toString(),
    );
  }
}
