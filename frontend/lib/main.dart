import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/company_admin/company_admin_dashboard.dart';
import 'screens/manager/manager_dashboard.dart';
import 'screens/super_admin/super_admin_dashboard.dart';
import 'screens/user/user_dashboard.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = AuthProvider();
  await auth.loadSavedAuth();
  runApp(
    ChangeNotifierProvider.value(
      value: auth,
      child: const ParkSphereApp(),
    ),
  );
}

class ParkSphereApp extends StatelessWidget {
  const ParkSphereApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ParkSphere Enterprise (৳ BDT)',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          if (!auth.isAuthenticated) {
            return const LoginScreen();
          }
          switch (auth.role) {
            case 'SUPER_ADMIN':
              return const SuperAdminDashboard();
            case 'COMPANY_ADMIN':
              return const CompanyAdminDashboard();
            case 'MANAGER':
            case 'WORKER':
              return const ManagerDashboard();
            default:
              return const UserDashboard();
          }
        },
      ),
    );
  }
}
