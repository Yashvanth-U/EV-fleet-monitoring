import 'package:flutter/material.dart';

import '../services/session_service.dart';

class AppNavigationShell extends StatelessWidget {
  const AppNavigationShell({
    super.key,
    required this.selectedIndex,
    required this.title,
    required this.body,
    required this.onNavigationSelected,
    this.subtitle,
  });

  final int selectedIndex;
  final String title;
  final String? subtitle;
  final Widget body;
  final ValueChanged<int> onNavigationSelected;

  @override
  Widget build(BuildContext context) {
    final bool isUser = SessionService.instance.isUser;

    return Scaffold(
      backgroundColor: const Color(0xFF07111E),

      // ========================================================
      // TOP APP BAR
      // ========================================================
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        elevation: 0,

        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ],
        ),

        leading: Builder(
          builder: (builderContext) {
            return IconButton(
              tooltip: 'Menu',
              onPressed: () {
                Scaffold.of(builderContext).openDrawer();
              },
              icon: const Icon(Icons.menu),
            );
          },
        ),

        actions: [
          IconButton(
            tooltip: 'Alerts',
            onPressed: () {
              final currentRoute = ModalRoute.of(context)?.settings.name;

              if (currentRoute != '/alerts') {
                Navigator.of(context).pushReplacementNamed('/alerts');
              }
            },
            icon: const Icon(Icons.notifications_outlined),
          ),

          IconButton(
            tooltip: isUser ? 'EV User' : 'Fleet Owner',
            onPressed: () {},
            icon: Icon(
              isUser
                  ? Icons.person_outline_rounded
                  : Icons.account_circle_outlined,
            ),
          ),

          const SizedBox(width: 6),
        ],
      ),

      // ========================================================
      // MOBILE DRAWER
      // ========================================================
      drawer: MediaQuery.of(context).size.width < 900
          ? _DashboardDrawer(
              fallbackSelectedIndex: selectedIndex,
              isUser: isUser,
            )
          : null,

      // ========================================================
      // BODY
      // ========================================================
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;

          if (isWide) {
            return Row(
              children: [
                SizedBox(
                  width: 240,
                  child: _DashboardDrawer(
                    fallbackSelectedIndex: selectedIndex,
                    isUser: isUser,
                  ),
                ),
                Expanded(child: body),
              ],
            );
          }

          return body;
        },
      ),
    );
  }
}

// ============================================================
// LEFT NAVIGATION
// ============================================================

class _DashboardDrawer extends StatelessWidget {
  const _DashboardDrawer({
    required this.fallbackSelectedIndex,
    required this.isUser,
  });

  final int fallbackSelectedIndex;
  final bool isUser;

  // ==========================================================
  // EV USER NAVIGATION
  // ==========================================================

  static const List<_NavItemData> _userItems = [
    _NavItemData(Icons.dashboard_outlined, 'Dashboard', '/user-dashboard'),
    _NavItemData(Icons.location_on_outlined, 'Live Location', '/tracking'),
    _NavItemData(Icons.battery_charging_full_outlined, 'Battery', '/battery'),
    _NavItemData(Icons.scale_outlined, 'Load Monitoring', '/load-monitoring'),
    _NavItemData(
      Icons.route_outlined,
      'Route & Charging',
      '/route-optimization',
    ),
    _NavItemData(Icons.notifications_active_outlined, 'Alerts', '/alerts'),
    _NavItemData(Icons.analytics_outlined, 'Analytics', '/analytics'),
    _NavItemData(Icons.settings_outlined, 'Settings', '/settings'),
    _NavItemData(Icons.logout_outlined, 'Logout', '/login'),
  ];

  // ==========================================================
  // FLEET OWNER NAVIGATION
  // ==========================================================

  static const List<_NavItemData> _fleetItems = [
    _NavItemData(Icons.dashboard_outlined, 'Dashboard', '/dashboard'),
    _NavItemData(Icons.local_shipping_outlined, 'Vehicles', '/vehicles'),
    _NavItemData(Icons.location_on_outlined, 'Live Tracking', '/tracking'),
    _NavItemData(
      Icons.battery_charging_full_outlined,
      'Battery Monitoring',
      '/battery',
    ),
    _NavItemData(Icons.scale_outlined, 'Load Monitoring', '/load-monitoring'),
    _NavItemData(
      Icons.route_outlined,
      'Route Optimization',
      '/route-optimization',
    ),
    _NavItemData(Icons.notifications_active_outlined, 'Alerts', '/alerts'),
    _NavItemData(Icons.analytics_outlined, 'Analytics', '/analytics'),
    _NavItemData(Icons.settings_outlined, 'Settings', '/settings'),
    _NavItemData(Icons.logout_outlined, 'Logout', '/login'),
  ];

  List<_NavItemData> get items {
    if (isUser) {
      return _userItems;
    }

    return _fleetItems;
  }

  // ==========================================================
  // SELECTED ITEM
  // ==========================================================

  int _selectedIndex(BuildContext context) {
    final currentRoute = ModalRoute.of(context)?.settings.name;

    if (currentRoute != null) {
      final index = items.indexWhere((item) => item.route == currentRoute);

      if (index != -1) {
        return index;
      }
    }

    // Existing shared screens use the Fleet Owner
    // index numbers. Convert them when the
    // currently logged-in role is EV User.
    if (isUser) {
      return _convertFleetIndexToUserIndex(fallbackSelectedIndex);
    }

    if (fallbackSelectedIndex >= 0 &&
        fallbackSelectedIndex < _fleetItems.length) {
      return fallbackSelectedIndex;
    }

    return 0;
  }

  int _convertFleetIndexToUserIndex(int fleetIndex) {
    switch (fleetIndex) {
      // Fleet Dashboard
      case 0:
        return 0;

      // Fleet Vehicles does not exist
      // for normal EV User.
      case 1:
        return 0;

      // Live Tracking
      case 2:
        return 1;

      // Battery Monitoring
      case 3:
        return 2;

      // Load Monitoring
      case 4:
        return 3;

      // Route Optimization
      case 5:
        return 4;

      // Alerts
      case 6:
        return 5;

      // Analytics
      case 7:
        return 6;

      // Settings
      case 8:
        return 7;

      // Logout
      case 9:
        return 8;

      default:
        return 0;
    }
  }

  // ==========================================================
  // LOGOUT
  // ==========================================================

  void _logout(BuildContext context) {
    SessionService.instance.logout();

    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  // ==========================================================
  // NAVIGATION
  // ==========================================================

  void _navigate(BuildContext context, _NavItemData item, bool isSelected) {
    if (item.route == '/login') {
      _logout(context);
      return;
    }

    if (isSelected) {
      return;
    }

    Navigator.of(context).pushReplacementNamed(item.route);
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _selectedIndex(context);

    return Drawer(
      backgroundColor: const Color(0xFF0F172A),
      child: SafeArea(
        child: Column(
          children: [
            // ==================================================
            // LOGO / ROLE
            // ==================================================
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF14B8A6).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isUser ? Icons.electric_car_rounded : Icons.electric_bolt,
                      color: const Color(0xFF14B8A6),
                      size: 24,
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isUser ? 'My EV' : 'EV Fleet',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                          ),
                        ),

                        const SizedBox(height: 2),

                        Text(
                          isUser
                              ? SessionService.instance.assignedVehicleId
                              : 'Monitoring System',
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Divider(color: Color(0xFF1E293B), height: 1),

            const SizedBox(height: 8),

            // ==================================================
            // NAVIGATION ITEMS
            // ==================================================
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];

                  final isSelected = index == selectedIndex;

                  final isLogout = item.route == '/login';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: ListTile(
                      dense: true,

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),

                      selected: isSelected,

                      selectedTileColor: const Color(
                        0xFF0F766E,
                      ).withValues(alpha: 0.20),

                      leading: Icon(
                        item.icon,
                        size: 21,
                        color: isSelected
                            ? const Color(0xFF5EEAD4)
                            : isLogout
                            ? const Color(0xFFF87171)
                            : const Color(0xFF94A3B8),
                      ),

                      title: Text(
                        item.label,
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : isLogout
                              ? const Color(0xFFFCA5A5)
                              : const Color(0xFFCBD5E1),
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),

                      onTap: () {
                        // Close mobile drawer.
                        if (MediaQuery.of(context).size.width < 900) {
                          Navigator.of(context).pop();
                        }

                        _navigate(context, item, isSelected);
                      },
                    ),
                  );
                },
              ),
            ),

            // ==================================================
            // USER / OWNER INFORMATION
            // ==================================================
            const Divider(color: Color(0xFF1E293B)),

            if (isUser)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 16,
                        backgroundColor: Color(0xFF14B8A6),
                        child: Icon(
                          Icons.person_rounded,
                          size: 18,
                          color: Color(0xFF07111E),
                        ),
                      ),

                      const SizedBox(width: 9),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'EV User',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),

                            const SizedBox(height: 2),

                            Text(
                              SessionService.instance.currentUserEmail ??
                                  'User',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(
                  children: [
                    Icon(Icons.sensors, color: Color(0xFF22C55E), size: 14),
                    SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'EV Fleet System Online',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 10,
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
}

// ============================================================
// NAVIGATION DATA
// ============================================================

class _NavItemData {
  const _NavItemData(this.icon, this.label, this.route);

  final IconData icon;
  final String label;
  final String route;
}
