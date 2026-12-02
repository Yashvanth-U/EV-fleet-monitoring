import 'package:flutter/material.dart';

import '../services/session_service.dart';

class UserNavigationShell extends StatelessWidget {
  final int selectedIndex;
  final Widget child;

  const UserNavigationShell({
    super.key,
    required this.selectedIndex,
    required this.child,
  });

  static const Color _background = Color(0xFF07111F);
  static const Color _sidebar = Color(0xFF0D1828);
  static const Color _accent = Color(0xFF00D6B4);

  void _navigate(BuildContext context, String route) {
    final currentRoute = ModalRoute.of(context)?.settings.name;

    if (currentRoute == route) {
      return;
    }

    Navigator.pushReplacementNamed(context, route);
  }

  void _logout(BuildContext context) {
    SessionService.instance.logout();

    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: Row(
        children: [
          if (MediaQuery.of(context).size.width >= 900) _buildSidebar(context),

          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _buildSidebar(BuildContext context) {
    return Container(
      width: 245,
      decoration: const BoxDecoration(
        color: _sidebar,
        border: Border(right: BorderSide(color: Color(0xFF1E2A3D))),
      ),
      child: SafeArea(
        child: Column(
          children: [
            _buildBrand(),

            const SizedBox(height: 18),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _navItem(
                    context: context,
                    index: 0,
                    icon: Icons.dashboard_rounded,
                    title: 'Dashboard',
                    route: '/user-dashboard',
                  ),

                  _navItem(
                    context: context,
                    index: 1,
                    icon: Icons.location_on_rounded,
                    title: 'Live Location',
                    route: '/tracking',
                  ),

                  _navItem(
                    context: context,
                    index: 2,
                    icon: Icons.battery_charging_full_rounded,
                    title: 'Battery',
                    route: '/battery',
                  ),

                  _navItem(
                    context: context,
                    index: 3,
                    icon: Icons.scale_rounded,
                    title: 'Load Monitoring',
                    route: '/load-monitoring',
                  ),

                  _navItem(
                    context: context,
                    index: 4,
                    icon: Icons.alt_route_rounded,
                    title: 'Route & Charging',
                    route: '/route-optimization',
                  ),

                  _navItem(
                    context: context,
                    index: 5,
                    icon: Icons.warning_amber_rounded,
                    title: 'Alerts',
                    route: '/alerts',
                  ),

                  _navItem(
                    context: context,
                    index: 6,
                    icon: Icons.analytics_outlined,
                    title: 'Analytics',
                    route: '/analytics',
                  ),

                  _navItem(
                    context: context,
                    index: 7,
                    icon: Icons.settings_outlined,
                    title: 'Settings',
                    route: '/settings',
                  ),
                ],
              ),
            ),

            const Divider(color: Color(0xFF1E2A3D), height: 1),

            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  _userInfo(),

                  const SizedBox(height: 10),

                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _logout(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.logout_rounded, color: Colors.redAccent),
                          SizedBox(width: 13),
                          Text(
                            'Logout',
                            style: TextStyle(
                              color: Colors.redAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrand() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 10),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _accent,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.electric_car_rounded,
              color: _background,
              size: 28,
            ),
          ),

          const SizedBox(width: 12),

          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My EV',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'EV-01',
                  style: TextStyle(
                    color: _accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _navItem({
    required BuildContext context,
    required int index,
    required IconData icon,
    required String title,
    required String route,
  }) {
    final bool selected = selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _navigate(context, route),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: selected
                  ? _accent.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected
                    ? _accent.withValues(alpha: 0.35)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: selected ? _accent : Colors.white54,
                ),

                const SizedBox(width: 13),

                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.white60,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      fontSize: 14,
                    ),
                  ),
                ),

                if (selected)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: _accent,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _userInfo() {
    final email = SessionService.instance.currentUserEmail ?? 'EV User';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 18,
            backgroundColor: _accent,
            child: Icon(Icons.person_rounded, color: _background, size: 20),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'EV User',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white38, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
