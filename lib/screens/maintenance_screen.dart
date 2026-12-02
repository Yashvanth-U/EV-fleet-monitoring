import 'package:flutter/material.dart';

import '../widgets/app_navigation_shell.dart';

class MaintenanceScreen extends StatelessWidget {
  static const String routeName = '/maintenance';

  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppNavigationShell(
      selectedIndex: 8,
      title: 'Maintenance',
      subtitle: 'Service schedule and vehicle health',
      onNavigationSelected: (index) {
        switch (index) {
          case 0:
            Navigator.of(context).pushReplacementNamed('/dashboard');
            break;
          case 1:
            Navigator.of(context).pushReplacementNamed('/vehicles');
            break;
          case 2:
            Navigator.of(context).pushReplacementNamed('/tracking');
            break;
          case 3:
            Navigator.of(context).pushReplacementNamed('/battery');
            break;
          case 4:
            Navigator.of(context).pushReplacementNamed('/route-optimization');
            break;
          case 5:
            Navigator.of(context).pushReplacementNamed('/alerts');
            break;
          case 6:
            Navigator.of(context).pushReplacementNamed('/analytics');
            break;
          case 7:
            Navigator.of(context).pushReplacementNamed('/settings');
            break;
          case 8:
            Navigator.of(context).pushReplacementNamed(MaintenanceScreen.routeName);
            break;
          default:
            Navigator.of(context).pop();
        }
      },
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: ListView(
          children: [
            Card(
              color: const Color(0xFF111C2E),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('Maintenance', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('Monitor service intervals, upcoming checks, and health issues.', style: TextStyle(color: Color(0xFF94A3B8))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _MaintenanceCard(title: 'Next Service', value: 'In 6 days', detail: 'Brake inspection and coolant level'),
            _MaintenanceCard(title: 'Battery Health', value: '92%', detail: 'Within normal range'),
            _MaintenanceCard(title: 'Tire Wear', value: 'Medium', detail: 'Rotate in 2 weeks'),
            _MaintenanceCard(title: 'Software Updates', value: '2 pending', detail: 'Vehicle firmware and fleet sync'),
          ],
        ),
      ),
    );
  }
}

class _MaintenanceCard extends StatelessWidget {
  const _MaintenanceCard({required this.title, required this.value, required this.detail});

  final String title;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),
      child: ListTile(
        leading: const Icon(Icons.build_outlined, color: Color(0xFF14B8A6)),
        title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        subtitle: Text(detail, style: const TextStyle(color: Color(0xFF94A3B8))),
        trailing: Text(value, style: const TextStyle(color: Color(0xFF5EEAD4), fontWeight: FontWeight.w700)),
      ),
    );
  }
}
