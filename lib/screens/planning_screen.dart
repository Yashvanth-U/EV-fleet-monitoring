import 'package:flutter/material.dart';

import '../widgets/app_navigation_shell.dart';

class PlanningScreen extends StatelessWidget {
  static const String routeName = '/planning';

  const PlanningScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppNavigationShell(
      selectedIndex: 8,
      title: 'Planning',
      subtitle: 'Fleet scheduling and resource allocation',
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
            Navigator.of(context).pushReplacementNamed(PlanningScreen.routeName);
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
                    Text('Planning Board', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('Coordinate next-day routes, charger availability, and team allocation.', style: TextStyle(color: Color(0xFF94A3B8))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: const [
                _PlanningCard(title: 'Route Slots', value: '12', detail: 'Assigned for tomorrow'),
                _PlanningCard(title: 'Charge Bays', value: '6', detail: 'Available now'),
                _PlanningCard(title: 'Crew Coverage', value: '95%', detail: 'All zones covered'),
                _PlanningCard(title: 'Pending Changes', value: '2', detail: 'Needs review'),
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
                    Text('Upcoming Schedule', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('06:00 • North route launch'),
                    SizedBox(height: 4),
                    Text('09:30 • Charger maintenance window'),
                    SizedBox(height: 4),
                    Text('14:00 • Supervisor review'),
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

class _PlanningCard extends StatelessWidget {
  const _PlanningCard({required this.title, required this.value, required this.detail});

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
