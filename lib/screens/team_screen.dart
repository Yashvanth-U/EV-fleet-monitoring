import 'package:flutter/material.dart';

import '../widgets/app_navigation_shell.dart';

class TeamScreen extends StatelessWidget {
  static const String routeName = '/team';

  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppNavigationShell(
      selectedIndex: 8,
      title: 'Team',
      subtitle: 'Operator and technician coordination',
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
            Navigator.of(context).pushReplacementNamed(TeamScreen.routeName);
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
                    Text('Fleet Team', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('Align operators, technicians, and supervisors around active fleet needs.', style: TextStyle(color: Color(0xFF94A3B8))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: const [
                _TeamCard(name: 'Ava Chen', role: 'Fleet Supervisor', status: 'On shift'),
                _TeamCard(name: 'Derek Hall', role: 'Maintenance Lead', status: 'Inspecting'),
                _TeamCard(name: 'Mina Patel', role: 'Dispatch Operator', status: 'Assigning'),
                _TeamCard(name: 'Luis Ortega', role: 'Charging Specialist', status: 'Available'),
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
                    Text('Shift Notes', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('Three priority vehicles need charge before 10:00.'),
                    SizedBox(height: 4),
                    Text('Tech review on south depot vehicles is scheduled for 11:30.'),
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

class _TeamCard extends StatelessWidget {
  const _TeamCard({required this.name, required this.role, required this.status});

  final String name;
  final String role;
  final String status;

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
              Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(role, style: const TextStyle(color: Color(0xFF94A3B8))),
              const SizedBox(height: 8),
              Text(status, style: const TextStyle(color: Color(0xFF5EEAD4), fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
