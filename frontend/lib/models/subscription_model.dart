class MembershipPlanModel {
  final int id;
  final int companyId;
  final String name;
  final double price;
  final int durationDays;
  final double discountPercent;
  final List<String> benefits;
  final bool active;

  const MembershipPlanModel({
    required this.id,
    required this.companyId,
    required this.name,
    required this.price,
    required this.durationDays,
    required this.discountPercent,
    required this.benefits,
    required this.active,
  });

  factory MembershipPlanModel.fromJson(Map<String, dynamic> json) {
    final csv = (json['benefitsCsv'] ?? 'Discounted Parking|Priority Access').toString();
    final parsedBenefits = csv
        .split('|')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return MembershipPlanModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      companyId: int.tryParse(json['companyId']?.toString() ?? '') ?? 0,
      name: (json['name'] ?? 'Standard Plan').toString(),
      price: double.tryParse(json['price']?.toString() ?? '') ?? 0.0,
      durationDays: int.tryParse(json['durationDays']?.toString() ?? '') ?? 30,
      discountPercent: double.tryParse(json['discountPercent']?.toString() ?? '') ?? 0.0,
      benefits: parsedBenefits,
      active: json['active'] != false,
    );
  }
}

class UserSubscriptionModel {
  final int id;
  final int userId;
  final int planId;
  final int companyId;
  final String planName;
  final double discountPercent;
  final double amountPaid;
  final String? startDate;
  final String? endDate;
  final String status;

  const UserSubscriptionModel({
    required this.id,
    required this.userId,
    required this.planId,
    required this.companyId,
    required this.planName,
    required this.discountPercent,
    required this.amountPaid,
    this.startDate,
    this.endDate,
    required this.status,
  });

  factory UserSubscriptionModel.fromJson(Map<String, dynamic> json) {
    return UserSubscriptionModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      userId: int.tryParse(json['userId']?.toString() ?? '') ?? 0,
      planId: int.tryParse(json['planId']?.toString() ?? '') ?? 0,
      companyId: int.tryParse(json['companyId']?.toString() ?? '') ?? 0,
      planName: (json['planName'] ?? 'Membership').toString(),
      discountPercent: double.tryParse(json['discountPercent']?.toString() ?? '') ?? 0.0,
      amountPaid: double.tryParse(json['amountPaid']?.toString() ?? '') ?? 0.0,
      startDate: json['startDate']?.toString(),
      endDate: json['endDate']?.toString(),
      status: (json['status'] ?? 'ACTIVE').toString().toUpperCase(),
    );
  }

  bool get isActive => status == 'ACTIVE';
}
