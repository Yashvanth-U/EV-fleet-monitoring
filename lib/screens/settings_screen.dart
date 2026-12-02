import 'package:flutter/material.dart';

import '../services/session_service.dart';
import '../widgets/app_navigation_shell.dart';

class SettingsScreen extends StatefulWidget {
  static const String routeName = '/settings';

  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // ============================================================
  // NOTIFICATION SETTINGS
  // ============================================================

  bool criticalAlerts = true;
  bool temperatureAlerts = true;
  bool lowBatteryAlerts = true;
  bool vehicleOfflineAlerts = true;
  bool loadAlerts = true;
  bool chargingAlerts = true;

  // ============================================================
  // FLEET OWNER THRESHOLDS
  // ============================================================

  double lowBatteryThreshold = 20;
  double temperatureThreshold = 45;

  double loadWarningThreshold = 7;
  double overloadThreshold = 9;

  // ============================================================
  // DISPLAY / SYSTEM SETTINGS
  // ============================================================

  String dashboardView = 'Detailed';
  String themeMode = 'Dark';

  String refreshRate = '5 seconds';
  String distanceUnit = 'Kilometers';
  String temperatureUnit = 'Celsius';

  double mapZoom = 13;

  // ============================================================
  // ROLE
  // ============================================================

  bool get _isEvUser => SessionService.instance.isUser;

  String get _assignedVehicleId => SessionService.instance.assignedVehicleId;

  String get _email =>
      SessionService.instance.currentUserEmail ?? 'Not available';

  // ============================================================
  // RESET
  // ============================================================

  void _resetSettings() {
    setState(() {
      criticalAlerts = true;
      temperatureAlerts = true;
      lowBatteryAlerts = true;
      vehicleOfflineAlerts = true;
      loadAlerts = true;
      chargingAlerts = true;

      lowBatteryThreshold = 20;
      temperatureThreshold = 45;

      loadWarningThreshold = 7;
      overloadThreshold = 9;

      dashboardView = 'Detailed';
      themeMode = 'Dark';

      refreshRate = '5 seconds';
      distanceUnit = 'Kilometers';
      temperatureUnit = 'Celsius';

      mapZoom = 13;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Settings restored to default values')),
    );
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  void _logout() {
    SessionService.instance.logout();

    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return AppNavigationShell(
      selectedIndex: 8,

      title: _isEvUser ? 'My Settings' : 'Settings',

      subtitle: _isEvUser
          ? 'Preferences and notifications for $_assignedVehicleId'
          : 'Fleet preferences, alert thresholds and system options',

      onNavigationSelected: (_) {},

      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            // ==================================================
            // PROFILE
            // ==================================================
            _ProfileCard(
              isUser: _isEvUser,
              email: _email,
              assignedVehicleId: _assignedVehicleId,
            ),

            const SizedBox(height: 18),

            // ==================================================
            // USER VEHICLE ACCESS
            // ==================================================
            if (_isEvUser) ...[
              _AssignedVehicleSection(vehicleId: _assignedVehicleId),

              const SizedBox(height: 18),
            ],

            // ==================================================
            // NOTIFICATIONS
            // ==================================================
            _SectionCard(
              title: _isEvUser
                  ? 'My Notification Preferences'
                  : 'Notification Preferences',

              icon: Icons.notifications_active_outlined,

              child: Column(
                children: [
                  _SwitchRow(
                    title: 'Critical Alerts',

                    subtitle: _isEvUser
                        ? 'Receive critical safety notifications for $_assignedVehicleId'
                        : 'Receive notifications for critical fleet events',

                    value: criticalAlerts,

                    onChanged: (value) {
                      setState(() {
                        criticalAlerts = value;
                      });
                    },
                  ),

                  _SwitchRow(
                    title: 'High Temperature Alerts',

                    subtitle: _isEvUser
                        ? 'Notify when your EV battery temperature becomes unsafe'
                        : 'Notify when a fleet vehicle battery temperature exceeds the warning limit',

                    value: temperatureAlerts,

                    onChanged: (value) {
                      setState(() {
                        temperatureAlerts = value;
                      });
                    },
                  ),

                  _SwitchRow(
                    title: 'Low Battery Alerts',

                    subtitle: _isEvUser
                        ? 'Notify when $_assignedVehicleId needs charging'
                        : 'Notify when a vehicle battery falls below the fleet threshold',

                    value: lowBatteryAlerts,

                    onChanged: (value) {
                      setState(() {
                        lowBatteryAlerts = value;
                      });
                    },
                  ),

                  _SwitchRow(
                    title: 'Load Alerts',

                    subtitle: _isEvUser
                        ? 'Receive load and overload notifications for $_assignedVehicleId'
                        : 'Receive load warning and overload notifications',

                    value: loadAlerts,

                    onChanged: (value) {
                      setState(() {
                        loadAlerts = value;
                      });
                    },
                  ),

                  _SwitchRow(
                    title: 'Vehicle Offline Alerts',

                    subtitle: _isEvUser
                        ? 'Notify when communication with $_assignedVehicleId is lost'
                        : 'Notify when communication with any fleet vehicle is lost',

                    value: vehicleOfflineAlerts,

                    onChanged: (value) {
                      setState(() {
                        vehicleOfflineAlerts = value;
                      });
                    },
                  ),

                  _SwitchRow(
                    title: 'Charging Notifications',

                    subtitle: _isEvUser
                        ? 'Receive charging start, stop and recommendation notifications'
                        : 'Receive vehicle charging status notifications',

                    value: chargingAlerts,

                    onChanged: (value) {
                      setState(() {
                        chargingAlerts = value;
                      });
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // ==================================================
            // FLEET OWNER THRESHOLDS
            // ==================================================
            if (!_isEvUser) ...[
              _SectionCard(
                title: 'Fleet Alert Thresholds',

                icon: Icons.tune_outlined,

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SettingDescription(
                      text:
                          'These limits control fleet-wide warning and safety conditions.',
                    ),

                    const SizedBox(height: 18),

                    _SliderSetting(
                      title: 'Low Battery Threshold',

                      value: lowBatteryThreshold,

                      minimum: 10,
                      maximum: 40,

                      divisions: 6,

                      valueText: '${lowBatteryThreshold.round()}%',

                      onChanged: (value) {
                        setState(() {
                          lowBatteryThreshold = value;
                        });
                      },
                    ),

                    const SizedBox(height: 18),

                    _SliderSetting(
                      title: 'Temperature Warning',

                      value: temperatureThreshold,

                      minimum: 35,
                      maximum: 60,

                      divisions: 5,

                      valueText: '${temperatureThreshold.round()}°C',

                      onChanged: (value) {
                        setState(() {
                          temperatureThreshold = value;
                        });
                      },
                    ),

                    const SizedBox(height: 18),

                    _SliderSetting(
                      title: 'Load Warning',

                      value: loadWarningThreshold,

                      minimum: 5,
                      maximum: 9,

                      divisions: 8,

                      valueText:
                          '${loadWarningThreshold.toStringAsFixed(1)} kg',

                      onChanged: (value) {
                        setState(() {
                          loadWarningThreshold = value;

                          if (overloadThreshold <= loadWarningThreshold) {
                            overloadThreshold = (loadWarningThreshold + 0.5)
                                .clamp(5.5, 10.0);
                          }
                        });
                      },
                    ),

                    const SizedBox(height: 18),

                    _SliderSetting(
                      title: 'Overload Threshold',

                      value: overloadThreshold,

                      minimum: 7,
                      maximum: 10,

                      divisions: 6,

                      valueText: '${overloadThreshold.toStringAsFixed(1)} kg',

                      onChanged: (value) {
                        setState(() {
                          overloadThreshold = value;

                          if (loadWarningThreshold >= overloadThreshold) {
                            loadWarningThreshold = (overloadThreshold - 0.5)
                                .clamp(5.0, 9.0);
                          }
                        });
                      },
                    ),

                    const SizedBox(height: 12),

                    Container(
                      width: double.infinity,

                      padding: const EdgeInsets.all(14),

                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),

                        borderRadius: BorderRadius.circular(12),

                        border: Border.all(color: const Color(0xFF334155)),
                      ),

                      child: const Row(
                        children: [
                          Icon(Icons.info_outline, color: Color(0xFF38BDF8)),

                          SizedBox(width: 10),

                          Expanded(
                            child: Text(
                              'The prototype load-cell capacity is 10 kg.',
                              style: TextStyle(color: Color(0xFFCBD5E1)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),
            ],

            // ==================================================
            // EV USER THRESHOLD INFORMATION
            // ==================================================
            if (_isEvUser) ...[
              _SectionCard(
                title: 'Safety Limits',

                icon: Icons.health_and_safety_outlined,

                child: const Column(
                  children: [
                    _ReadOnlySettingRow(
                      icon: Icons.battery_alert_outlined,

                      title: 'Low Battery Warning',

                      value: '20%',

                      subtitle: 'Managed by Fleet Owner',
                    ),

                    _ReadOnlySettingRow(
                      icon: Icons.thermostat_outlined,

                      title: 'Temperature Warning',

                      value: '45°C',

                      subtitle: 'Managed by Fleet Owner',
                    ),

                    _ReadOnlySettingRow(
                      icon: Icons.scale_outlined,

                      title: 'Load Warning',

                      value: '7.0 kg',

                      subtitle: 'Managed by Fleet Owner',
                    ),

                    _ReadOnlySettingRow(
                      icon: Icons.warning_amber_rounded,

                      title: 'Overload Limit',

                      value: '9.0 kg',

                      subtitle: '10 kg prototype load cell',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),
            ],

            // ==================================================
            // DATA & MONITORING
            // ==================================================
            _SectionCard(
              title: 'Monitoring Preferences',

              icon: Icons.monitor_heart_outlined,

              child: Wrap(
                spacing: 18,
                runSpacing: 18,
                children: [
                  _DropdownSetting(
                    label: 'Refresh Rate',

                    value: refreshRate,

                    items: const [
                      '2 seconds',
                      '5 seconds',
                      '10 seconds',
                      '30 seconds',
                    ],

                    onChanged: (value) {
                      setState(() {
                        refreshRate = value;
                      });
                    },
                  ),

                  _DropdownSetting(
                    label: 'Distance Unit',

                    value: distanceUnit,

                    items: const ['Kilometers', 'Miles'],

                    onChanged: (value) {
                      setState(() {
                        distanceUnit = value;
                      });
                    },
                  ),

                  _DropdownSetting(
                    label: 'Temperature Unit',

                    value: temperatureUnit,

                    items: const ['Celsius', 'Fahrenheit'],

                    onChanged: (value) {
                      setState(() {
                        temperatureUnit = value;
                      });
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // ==================================================
            // MAP
            // ==================================================
            _SectionCard(
              title: 'Map Preferences',

              icon: Icons.map_outlined,

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Default Map Zoom: ${mapZoom.toStringAsFixed(0)}',

                    style: const TextStyle(
                      color: Colors.white,

                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  Slider(
                    value: mapZoom,

                    min: 8,
                    max: 18,

                    divisions: 10,

                    label: mapZoom.toStringAsFixed(0),

                    onChanged: (value) {
                      setState(() {
                        mapZoom = value;
                      });
                    },
                  ),

                  const Text(
                    'This preference can be connected to the Live Location and Route maps later.',

                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // ==================================================
            // DISPLAY
            // ==================================================
            _SectionCard(
              title: 'Display Preferences',

              icon: Icons.dashboard_customize_outlined,

              child: Wrap(
                spacing: 18,
                runSpacing: 18,
                children: [
                  _DropdownSetting(
                    label: 'Dashboard View',

                    value: dashboardView,

                    items: const ['Detailed', 'Compact'],

                    onChanged: (value) {
                      setState(() {
                        dashboardView = value;
                      });
                    },
                  ),

                  _DropdownSetting(
                    label: 'App Theme',

                    value: themeMode,

                    items: const ['Dark', 'Light', 'System'],

                    onChanged: (value) {
                      setState(() {
                        themeMode = value;
                      });
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // ==================================================
            // ACCOUNT
            // ==================================================
            _SectionCard(
              title: 'Account & Security',

              icon: Icons.admin_panel_settings_outlined,

              child: Column(
                children: [
                  _ActionTile(
                    icon: Icons.person_outline,

                    title: 'Profile Settings',

                    subtitle: _isEvUser
                        ? 'Manage your account information'
                        : 'Manage Fleet Owner account information',

                    onTap: () {
                      _showSimpleDialog(
                        context,

                        'Profile Settings',

                        'Profile editing will be connected with Firebase Authentication later.',
                      );
                    },
                  ),

                  _ActionTile(
                    icon: Icons.lock_outline,

                    title: 'Change Password',

                    subtitle: 'Update account password',

                    onTap: () {
                      _showSimpleDialog(
                        context,

                        'Change Password',

                        'Password reset will be connected with Firebase Authentication later.',
                      );
                    },
                  ),

                  _ActionTile(
                    icon: Icons.support_agent_outlined,

                    title: 'Help & Support',

                    subtitle: 'Get assistance with the EV monitoring system',

                    onTap: () {
                      _showSimpleDialog(
                        context,

                        'Help & Support',

                        'Help and support information can be added here.',
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // ==================================================
            // RESET
            // ==================================================
            _SectionCard(
              title: 'Reset Preferences',

              icon: Icons.restart_alt,

              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Restore Default Settings',

                          style: TextStyle(
                            color: Colors.white,

                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        SizedBox(height: 4),

                        Text(
                          'Reset notification, display and monitoring preferences.',

                          style: TextStyle(color: Color(0xFF94A3B8)),
                        ),
                      ],
                    ),
                  ),

                  OutlinedButton.icon(
                    onPressed: _confirmReset,

                    icon: const Icon(Icons.restore),

                    label: const Text('Reset'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // ==================================================
            // LOGOUT
            // ==================================================
            Card(
              color: const Color(0xFF111C2E),

              child: Padding(
                padding: const EdgeInsets.all(18),

                child: SizedBox(
                  width: double.infinity,

                  child: ElevatedButton.icon(
                    onPressed: _confirmLogout,

                    icon: const Icon(Icons.logout),

                    label: Text(
                      _isEvUser
                          ? 'Logout from EV User Account'
                          : 'Logout from Fleet Owner Account',
                    ),

                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFB91C1C),

                      foregroundColor: Colors.white,

                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SIMPLE DIALOG
  // ============================================================

  void _showSimpleDialog(BuildContext context, String title, String message) {
    showDialog<void>(
      context: context,

      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF111C2E),

          title: Text(title, style: const TextStyle(color: Colors.white)),

          content: Text(
            message,

            style: const TextStyle(color: Color(0xFFCBD5E1)),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },

              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // RESET CONFIRMATION
  // ============================================================

  void _confirmReset() {
    showDialog<void>(
      context: context,

      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF111C2E),

          title: const Text(
            'Reset Settings?',

            style: TextStyle(color: Colors.white),
          ),

          content: const Text(
            'All settings on this page will return to their default values.',

            style: TextStyle(color: Color(0xFFCBD5E1)),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },

              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();

                _resetSettings();
              },

              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // LOGOUT CONFIRMATION
  // ============================================================

  void _confirmLogout() {
    showDialog<void>(
      context: context,

      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF111C2E),

          title: const Text('Logout?', style: TextStyle(color: Colors.white)),

          content: Text(
            _isEvUser
                ? 'Do you want to logout from your EV User account?'
                : 'Do you want to logout from the Fleet Owner account?',

            style: const TextStyle(color: Color(0xFFCBD5E1)),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },

              child: const Text('Cancel'),
            ),

            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();

                _logout();
              },

              icon: const Icon(Icons.logout),

              label: const Text('Logout'),

              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB91C1C),

                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );
  }
}

// ============================================================
// PROFILE CARD
// ============================================================

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.isUser,
    required this.email,
    required this.assignedVehicleId,
  });

  final bool isUser;

  final String email;

  final String assignedVehicleId;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Row(
          children: [
            Container(
              width: 62,
              height: 62,

              decoration: const BoxDecoration(
                shape: BoxShape.circle,

                color: Color(0xFF1E293B),
              ),

              child: Icon(
                isUser ? Icons.electric_car : Icons.admin_panel_settings,

                color: const Color(0xFF5EEAD4),

                size: 32,
              ),
            ),

            const SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    isUser ? 'EV User' : 'Fleet Owner',

                    style: const TextStyle(
                      color: Colors.white,

                      fontSize: 20,

                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(email, style: const TextStyle(color: Color(0xFFCBD5E1))),

                  const SizedBox(height: 4),

                  Text(
                    isUser
                        ? 'Assigned Vehicle: $assignedVehicleId'
                        : 'Fleet management access',

                    style: const TextStyle(
                      color: Color(0xFF94A3B8),

                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),

              decoration: BoxDecoration(
                color: const Color(0xFF22C55E).withValues(alpha: 0.10),

                borderRadius: BorderRadius.circular(999),

                border: Border.all(
                  color: const Color(0xFF22C55E).withValues(alpha: 0.35),
                ),
              ),

              child: Row(
                mainAxisSize: MainAxisSize.min,

                children: [
                  const Icon(
                    Icons.verified_user_outlined,

                    color: Color(0xFF22C55E),

                    size: 15,
                  ),

                  const SizedBox(width: 5),

                  Text(
                    isUser ? 'USER' : 'OWNER',

                    style: const TextStyle(
                      color: Color(0xFF22C55E),

                      fontSize: 9,

                      fontWeight: FontWeight.w800,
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
// ASSIGNED VEHICLE
// ============================================================

class _AssignedVehicleSection extends StatelessWidget {
  const _AssignedVehicleSection({required this.vehicleId});

  final String vehicleId;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Vehicle Access',

      icon: Icons.electric_car_outlined,

      child: Container(
        width: double.infinity,

        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),

          borderRadius: BorderRadius.circular(12),

          border: Border.all(
            color: const Color(0xFF22C55E).withValues(alpha: 0.35),
          ),
        ),

        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,

              decoration: BoxDecoration(
                color: const Color(0xFF22C55E).withValues(alpha: 0.10),

                borderRadius: BorderRadius.circular(11),
              ),

              child: const Icon(Icons.electric_car, color: Color(0xFF5EEAD4)),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  const Text(
                    'Assigned Vehicle',

                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    vehicleId,

                    style: const TextStyle(
                      color: Colors.white,

                      fontSize: 18,

                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  const SizedBox(height: 3),

                  const Text(
                    'You can view and monitor only this EV.',

                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                  ),
                ],
              ),
            ),

            const Icon(Icons.lock_outline, color: Color(0xFF22C55E)),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SECTION CARD
// ============================================================

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;

  final IconData icon;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFF5EEAD4)),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    title,

                    style: const TextStyle(
                      color: Colors.white,

                      fontSize: 18,

                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            child,
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SWITCH ROW
// ============================================================

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;

  final String subtitle;

  final bool value;

  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,

      value: value,

      onChanged: onChanged,

      activeThumbColor: const Color(0xFF14B8A6),

      title: Text(
        title,

        style: const TextStyle(
          color: Colors.white,

          fontWeight: FontWeight.w600,
        ),
      ),

      subtitle: Text(
        subtitle,

        style: const TextStyle(color: Color(0xFF94A3B8)),
      ),
    );
  }
}

// ============================================================
// SLIDER SETTING
// ============================================================

class _SliderSetting extends StatelessWidget {
  const _SliderSetting({
    required this.title,
    required this.value,
    required this.minimum,
    required this.maximum,
    required this.divisions,
    required this.valueText,
    required this.onChanged,
  });

  final String title;

  final double value;

  final double minimum;

  final double maximum;

  final int divisions;

  final String valueText;

  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,

                style: const TextStyle(
                  color: Colors.white,

                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),

              decoration: BoxDecoration(
                color: const Color(0xFF14B8A6).withValues(alpha: 0.12),

                borderRadius: BorderRadius.circular(999),
              ),

              child: Text(
                valueText,

                style: const TextStyle(
                  color: Color(0xFF5EEAD4),

                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),

        Slider(
          value: value,

          min: minimum,

          max: maximum,

          divisions: divisions,

          label: valueText,

          onChanged: onChanged,
        ),
      ],
    );
  }
}

// ============================================================
// DESCRIPTION
// ============================================================

class _SettingDescription extends StatelessWidget {
  const _SettingDescription({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,

      style: const TextStyle(color: Color(0xFF94A3B8), height: 1.4),
    );
  }
}

// ============================================================
// READ ONLY SETTING
// ============================================================

class _ReadOnlySettingRow extends StatelessWidget {
  const _ReadOnlySettingRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;

  final String title;

  final String value;

  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),

      padding: const EdgeInsets.all(13),

      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),

        borderRadius: BorderRadius.circular(11),

        border: Border.all(color: const Color(0xFF334155)),
      ),

      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF5EEAD4), size: 20),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  title,

                  style: const TextStyle(
                    color: Colors.white,

                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  subtitle,

                  style: const TextStyle(
                    color: Color(0xFF94A3B8),

                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),

          Text(
            value,

            style: const TextStyle(
              color: Color(0xFF5EEAD4),

              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(width: 8),

          const Icon(Icons.lock_outline, color: Color(0xFF64748B), size: 16),
        ],
      ),
    );
  }
}

// ============================================================
// DROPDOWN SETTING
// ============================================================

class _DropdownSetting extends StatelessWidget {
  const _DropdownSetting({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;

  final String value;

  final List<String> items;

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 230,

      child: DropdownButtonFormField<String>(
        initialValue: value,

        dropdownColor: const Color(0xFF111C2E),

        style: const TextStyle(color: Colors.white),

        decoration: InputDecoration(
          labelText: label,

          labelStyle: const TextStyle(color: Color(0xFF94A3B8)),

          filled: true,

          fillColor: const Color(0xFF0F172A),

          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),

        items: items.map((item) {
          return DropdownMenuItem(value: item, child: Text(item));
        }).toList(),

        onChanged: (value) {
          if (value != null) {
            onChanged(value);
          }
        },
      ),
    );
  }
}

// ============================================================
// ACTION TILE
// ============================================================

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;

  final String title;

  final String subtitle;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,

      leading: Icon(icon, color: const Color(0xFF5EEAD4)),

      title: Text(
        title,

        style: const TextStyle(
          color: Colors.white,

          fontWeight: FontWeight.w600,
        ),
      ),

      subtitle: Text(
        subtitle,

        style: const TextStyle(color: Color(0xFF94A3B8)),
      ),

      trailing: const Icon(Icons.chevron_right, color: Color(0xFF64748B)),

      onTap: onTap,
    );
  }
}
