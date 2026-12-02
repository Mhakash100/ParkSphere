class UserModel {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final String status;
  final bool active;
  final int? companyId;
  final int? locationId;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.status,
    required this.active,
    this.companyId,
    this.locationId,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: _toInt(json['id']) ?? 0,
      name: (json['name'] ?? 'Unknown User').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      role: (json['role'] ?? 'CUSTOMER').toString().toUpperCase(),
      status: (json['status'] ?? 'PENDING').toString().toUpperCase(),
      active: json['active'] == true,
      companyId: _toInt(json['companyId']),
      locationId: _toInt(json['locationId']),
    );
  }

  String get roleDisplayName {
    switch (role) {
      case 'SUPER_ADMIN':
        return 'Super Administrator';
      case 'COMPANY_ADMIN':
        return 'Company Administrator';
      case 'MANAGER':
        return 'Parking Manager';
      case 'WORKER':
        return 'Parking Attendant';
      default:
        return 'Customer';
    }
  }

  static int? _toInt(dynamic v) => v == null ? null : int.tryParse(v.toString());
}
