import 'package:flutter/material.dart';

import '../widgets/app_navigation_shell.dart';

class SupportScreen extends StatelessWidget {
  static const String routeName = '/support';

  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppNavigationShell(
      selectedIndex: 8,
      title: 'Support',
      subtitle: 'Service requests and fleet assistance',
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
            Navigator.of(context).pushReplacementNamed(SupportScreen.routeName);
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
                    Text('Support Desk', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('Manage service tickets, customer requests, and issue escalation.', style: TextStyle(color: Color(0xFF94A3B8))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: const [
                _SupportCard(title: 'Open Tickets', value: '7', detail: 'Awaiting response'),
                _SupportCard(title: 'Resolved Today', value: '12', detail: 'Closed successfully'),
                _SupportCard(title: 'Escalations', value: '2', detail: 'High priority'),
                _SupportCard(title: 'Avg. Response', value: '12m', detail: 'Target met'),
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
                    Text('Latest Requests', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('Charging delay • North depot'),
                    SizedBox(height: 4),
                    Text('Vehicle range concern • West zone'),
                    SizedBox(height: 4),
                    Text('App issue reported • Mobile client'),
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

class _SupportCard extends StatelessWidget {
  const _SupportCard({required this.title, required this.value, required this.detail});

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
