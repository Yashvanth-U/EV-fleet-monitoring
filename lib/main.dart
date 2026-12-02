import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';

// USER DASHBOARD
import 'screens/user/user_dashboard_screen.dart';

// FLEET OWNER SCREENS
import 'screens/dashboard_screen.dart';
import 'screens/vehicles_screen.dart';
import 'screens/tracking_screen.dart';
import 'screens/battery_screen.dart';
import 'screens/load_monitoring_screen.dart';
import 'screens/alerts_screen.dart';
import 'screens/route_optimization_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/maintenance_screen.dart';
import 'screens/operations_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/team_screen.dart';
import 'screens/planning_screen.dart';
import 'screens/compliance_screen.dart';
import 'screens/support_screen.dart';
import 'screens/finance_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const EvFleetMonitoringApp());
}

class EvFleetMonitoringApp extends StatelessWidget {
  const EvFleetMonitoringApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      title: 'EV Fleet Monitoring',

      theme: ThemeData(
        useMaterial3: true,

        scaffoldBackgroundColor: const Color(0xFF07111E),

        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF14B8A6),
          brightness: Brightness.dark,
          primary: const Color(0xFF14B8A6),
          secondary: const Color(0xFF22C55E),
          surface: const Color(0xFF111C2E),
        ),

        textTheme: GoogleFonts.interTextTheme(),

        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F172A),
          foregroundColor: Colors.white,
        ),

        cardTheme: const CardThemeData(
          color: Color(0xFF111C2E),
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),

        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Color(0xFF0F172A),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          labelStyle: TextStyle(color: Color(0xFF94A3B8)),
          prefixIconColor: Color(0xFF14B8A6),
        ),
      ),

      initialRoute: SplashScreen.routeName,

      routes: {
        // =========================
        // START / LOGIN
        // =========================
        SplashScreen.routeName: (_) => const SplashScreen(),

        LoginScreen.routeName: (_) => const LoginScreen(),

        // =========================
        // EV USER DASHBOARD
        // =========================
        '/user-dashboard': (_) => const UserDashboardScreen(),

        // =========================
        // FLEET OWNER DASHBOARD
        // =========================
        DashboardScreen.routeName: (_) => const DashboardScreen(),

        VehiclesScreen.routeName: (_) => const VehiclesScreen(),

        // =========================
        // SHARED SCREENS
        // =========================
        TrackingScreen.routeName: (_) => const TrackingScreen(),

        BatteryScreen.routeName: (_) => const BatteryScreen(),

        LoadMonitoringScreen.routeName: (_) => const LoadMonitoringScreen(),

        AlertsScreen.routeName: (_) => const AlertsScreen(),

        RouteOptimizationScreen.routeName: (_) =>
            const RouteOptimizationScreen(),

        AnalyticsScreen.routeName: (_) => const AnalyticsScreen(),

        SettingsScreen.routeName: (_) => const SettingsScreen(),

        // =========================
        // FLEET MANAGEMENT SCREENS
        // =========================
        MaintenanceScreen.routeName: (_) => const MaintenanceScreen(),

        OperationsScreen.routeName: (_) => const OperationsScreen(),

        ReportsScreen.routeName: (_) => const ReportsScreen(),

        TeamScreen.routeName: (_) => const TeamScreen(),

        PlanningScreen.routeName: (_) => const PlanningScreen(),

        ComplianceScreen.routeName: (_) => const ComplianceScreen(),

        SupportScreen.routeName: (_) => const SupportScreen(),

        FinanceScreen.routeName: (_) => const FinanceScreen(),
      },
    );
  }
}
