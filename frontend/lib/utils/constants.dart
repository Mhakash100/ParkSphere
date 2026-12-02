import 'package:intl/intl.dart';
export '../theme/app_colors.dart';
export '../theme/app_typography.dart';
export '../theme/app_theme.dart';

class AppFormatters {
  AppFormatters._();

  static const String currencySymbol = '৳';

  static String currency(dynamic value, {int decimals = 2}) {
    final num parsed = value is num
        ? value
        : (double.tryParse(value?.toString() ?? '') ?? 0.0);
    return '$currencySymbol${parsed.toStringAsFixed(decimals)}';
  }

  static String compactCurrency(dynamic value) {
    final num parsed = value is num
        ? value
        : (double.tryParse(value?.toString() ?? '') ?? 0.0);
    if (parsed.abs() >= 1000000) {
      return '$currencySymbol${(parsed / 1000000).toStringAsFixed(2)}M';
    }
    if (parsed.abs() >= 10000) {
      return '$currencySymbol${(parsed / 1000).toStringAsFixed(1)}K';
    }
    return '$currencySymbol${parsed.toStringAsFixed(2)}';
  }

  static String dateTime(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso);
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return iso.replaceFirst('T', ' ').split('.').first;
    }
  }

  static String shortTime(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso);
      return DateFormat('hh:mm a').format(dt);
    } catch (_) {
      if (iso.length >= 16) return iso.substring(11, 16);
      return iso;
    }
  }

  static String durationMinutes(int? minutes) {
    if (minutes == null || minutes <= 0) return '0m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  static const List<String> vehicleTypes = [
    'CAR',
    'MOTORCYCLE',
    'SUV',
    'VAN',
    'OTHER',
  ];

  static const List<String> bangladeshCities = [
    'Dhaka',
    'Chattogram',
    'Sylhet',
    'Rajshahi',
    'Khulna',
    'Barishal',
    'Rangpur',
    'Mymensingh',
    'Cumilla',
    'Gazipur',
    'Narayanganj',
    'Other',
  ];

  static const List<String> paymentMethods = [
    'bKash',
    'Nagad',
    'Rocket',
    'Card',
    'Digital Wallet',
  ];
}
