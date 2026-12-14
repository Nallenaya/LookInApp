import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/role_access_screen.dart';
import 'screens/hrd/hrd_dashboard.dart';
import 'screens/karyawan/employee_dashboard.dart';

void main() {
  runApp(const LookInApp());
}

class LookInApp extends StatelessWidget {
  const LookInApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => AuthProvider())],
      child: MaterialApp(
        title: 'LookIn Presensi',
        debugShowCheckedModeBanner: false,
        home: const AuthWrapper(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/hrd': (context) => const HrdDashboard(),
          '/employee': (context) => const EmployeeDashboard(),
        },
      ),
    );
  }
}

/// Checks stored authentication state once at startup and routes accordingly.
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  late Future<void> _authCheckFuture;

  @override
  void initState() {
    super.initState();
    _authCheckFuture = context.read<AuthProvider>().checkAuthStatus();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _authCheckFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: Colors.blue)),
          );
        }

        return Consumer<AuthProvider>(
          builder: (context, auth, child) {
            if (auth.isAuthenticated) {
              final isMobile = !kIsWeb &&
                  (defaultTargetPlatform == TargetPlatform.android ||
                      defaultTargetPlatform == TargetPlatform.iOS);

              if (auth.role == 'admin') {
                return const RoleAccessScreen(
                  message:
                      'Admin menggunakan web Laravel. Silakan buka alamat backend melalui browser komputer.',
                );
              }
              if (auth.role == 'hrd' || auth.role == 'karyawan') {
                if (!isMobile) {
                  return const RoleAccessScreen(
                    message:
                        'Akun HRD dan karyawan digunakan melalui aplikasi mobile.',
                  );
                }
                return auth.role == 'hrd'
                    ? const HrdDashboard()
                    : const EmployeeDashboard();
              }
              return const RoleAccessScreen(
                message: 'Role akun tidak dikenali. Hubungi administrator.',
              );
            }

            return const LoginScreen();
          },
        );
      },
    );
  }
}
