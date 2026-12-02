import 'package:flutter/material.dart';

import '../widgets/app_navigation_shell.dart';

class ReportsScreen extends StatelessWidget {
  static const String routeName = '/reports';

  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppNavigationShell(
      selectedIndex: 8,
      title: 'Reports',
      subtitle: 'Fleet performance and compliance summaries',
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
            Navigator.of(context).pushReplacementNamed(ReportsScreen.routeName);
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
                    Text('Fleet Reports', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('Review weekly reports, compliance status, and operational summaries.', style: TextStyle(color: Color(0xFF94A3B8))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: const [
                _ReportCard(title: 'Weekly Utilization', value: '84%', detail: 'Above target'),
                _ReportCard(title: 'Energy Efficiency', value: '91%', detail: 'Improved vs last week'),
                _ReportCard(title: 'Compliance', value: '100%', detail: 'All checks completed'),
                _ReportCard(title: 'Downtime', value: '2.3%', detail: 'Lower than average'),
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
                    Text('Recent Report Activity', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('Daily Operations Report • Generated 08:30'),
                    SizedBox(height: 4),
                    Text('Maintenance Summary • Generated 07:10'),
                    SizedBox(height: 4),
                    Text('Energy Outlook • Generated 06:45'),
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

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.title, required this.value, required this.detail});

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
