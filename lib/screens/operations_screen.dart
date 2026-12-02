import 'package:flutter/material.dart';

import '../widgets/app_navigation_shell.dart';

class OperationsScreen extends StatelessWidget {
  static const String routeName = '/operations';

  const OperationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppNavigationShell(
      selectedIndex: 8,
      title: 'Operations',
      subtitle: 'Dispatch view and fleet readiness',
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
            Navigator.of(context).pushReplacementNamed(OperationsScreen.routeName);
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
                    Text('Operations Overview', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('Coordinate dispatch, readiness, and vehicle assignment from a central view.', style: TextStyle(color: Color(0xFF94A3B8))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: const [
                _OpsCard(title: 'Ready for Dispatch', value: '18', detail: 'Vehicles available now'),
                _OpsCard(title: 'In Transit', value: '9', detail: 'Active assignments'),
                _OpsCard(title: 'Charging', value: '4', detail: 'Vehicles replenishing'),
                _OpsCard(title: 'Pending Requests', value: '3', detail: 'Awaiting operator action'),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              color: const Color(0xFF111C2E),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('Dispatch Queue', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('North Hub • 2 vehicles required by 09:30'),
                    SizedBox(height: 4),
                    Text('West Depot • 1 vehicle required by 11:00'),
                    SizedBox(height: 4),
                    Text('South Zone • 3 vehicles required by 13:15'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpsCard extends StatelessWidget {
  const _OpsCard({required this.title, required this.value, required this.detail});

  final String title;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),
      child: SizedBox(
        width: 180,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Color(0xFF94A3B8))),
              const SizedBox(height: 8),
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(detail, style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
