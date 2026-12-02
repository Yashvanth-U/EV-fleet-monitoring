import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/session_service.dart';
import '../widgets/app_navigation_shell.dart';

class AlertsScreen extends StatefulWidget {
  static const String routeName = '/alerts';

  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  static const Color bg = Color(0xFF071321);
  static const Color panel = Color(0xFF0D1B2B);
  static const Color border = Color(0xFF24354A);
  static const Color teal = Color(0xFF00D6B8);
  static const Color muted = Color(0xFF91A2B7);
  static const Color critical = Color(0xFFFF5263);
  static const Color warning = Color(0xFFFFB020);
  static const Color info = Color(0xFF27B7FF);
  static const Color success = Color(0xFF36D99A);

  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final Set<String> acknowledgedIds = {};
  final TextEditingController searchController = TextEditingController();

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> ev01Stream;

  String severityFilter = 'All';
  String vehicleFilter = 'All Vehicles';
  String statusFilter = 'All Status';
  String searchText = '';

  bool get isEvUser => SessionService.instance.isUser;

  @override
  void initState() {
    super.initState();
    ev01Stream = firestore.collection('vehicles').doc('EV-01').snapshots();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void navigate(BuildContext context, int index) {
    const routes = <int, String>{
      0: '/dashboard',
      1: '/vehicles',
      2: '/tracking',
      3: '/battery',
      4: '/load-monitoring',
      5: '/route-optimization',
      7: '/analytics',
      8: '/settings',
      9: '/login',
    };

    final route = routes[index];
    if (route != null) {
      Navigator.of(context).pushReplacementNamed(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppNavigationShell(
      selectedIndex: 6,
      title: isEvUser ? 'My Alerts' : 'Fleet Alerts',
      subtitle: 'Real-time vehicle alerts and fleet warnings',
      onNavigationSelected: (index) => navigate(context, index),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: ev01Stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _ErrorPanel(
              message: snapshot.error.toString(),
              onRetry: () => setState(() {}),
            );
          }

          if (!snapshot.hasData) {
            return const _LoadingPanel();
          }

          final document = snapshot.data!;
          final records = <_VehicleRecord>[];
          final liveData = document.data();

          if (document.exists && liveData != null) {
            records.add(
              _VehicleRecord(id: 'EV-01', data: liveData, isDemo: false),
            );
          }

          // Only EV-01 is real. The other vehicles are local demo examples.
          if (!isEvUser) {
            records.addAll(_demoVehicles);
          }

          final alerts =
              createAlerts(records)
                  .map(
                    (alert) => alert.copyWith(
                      acknowledged: acknowledgedIds.contains(alert.id),
                    ),
                  )
                  .toList()
                ..sort(sortAlerts);

          final rawStatus =
              (liveData?['vehicleStatus'] ?? liveData?['status'] ?? 'Active')
                  .toString()
                  .toLowerCase();

          final ev01Active =
              document.exists &&
              !rawStatus.contains('offline') &&
              !rawStatus.contains('disconnect') &&
              rawStatus != 'error' &&
              rawStatus != 'fault';

          return buildPage(
            records,
            alerts,
            ev01Exists: document.exists,
            ev01Active: ev01Active,
          );
        },
      ),
    );
  }

  Widget buildPage(
    List<_VehicleRecord> records,
    List<_AlertItem> alerts, {
    required bool ev01Exists,
    required bool ev01Active,
  }) {
    final vehicleIds = isEvUser
        ? const ['EV-01']
        : const ['EV-01', 'EV-02', 'EV-03', 'EV-04'];

    final criticalCount = alerts.where((a) => a.severity == 'Critical').length;
    final warningCount = alerts.where((a) => a.severity == 'Warning').length;
    final infoCount = alerts.where((a) => a.severity == 'Info').length;
    final activeVehicles = records.where((r) => r.isActive).length;

    final query = searchText.trim().toLowerCase();

    final filtered = alerts.where((alert) {
      final matchesSeverity =
          severityFilter == 'All' || alert.severity == severityFilter;

      final matchesVehicle =
          vehicleFilter == 'All Vehicles' || alert.vehicleId == vehicleFilter;

      final matchesStatus =
          statusFilter == 'All Status' ||
          (statusFilter == 'Active' && !alert.acknowledged) ||
          (statusFilter == 'Acknowledged' && alert.acknowledged);

      final matchesSearch =
          query.isEmpty ||
          alert.title.toLowerCase().contains(query) ||
          alert.message.toLowerCase().contains(query) ||
          alert.vehicleId.toLowerCase().contains(query);

      return matchesSeverity &&
          matchesVehicle &&
          matchesStatus &&
          matchesSearch;
    }).toList();

    return Container(
      color: bg,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            pageHeader(ev01Exists, ev01Active),
            const SizedBox(height: 16),
            summaryCards(
              criticalCount,
              warningCount,
              infoCount,
              activeVehicles,
            ),
            const SizedBox(height: 14),
            filterBar(vehicleIds),
            const SizedBox(height: 18),
            Row(
              children: [
                const Icon(
                  Icons.notifications_active_outlined,
                  color: teal,
                  size: 19,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Current Alerts (${filtered.length})',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  isEvUser ? 'EV-01 LIVE' : 'EV-01 LIVE • EV-02–EV-04 DEMO',
                  style: const TextStyle(
                    color: muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (!ev01Exists && !isEvUser)
              const _Notice(
                text:
                    'EV-01 was not found in Firestore. Demo vehicles are shown, but live telemetry is unavailable.',
              ),
            if (records.isEmpty)
              const _EmptyPanel(
                title: 'EV-01 data not found',
                message: 'Check that vehicles/EV-01 exists in Firestore.',
              )
            else if (filtered.isEmpty)
              const _EmptyPanel(
                title: 'No alerts match your filters',
                message:
                    'There are no matching alerts for the selected filters.',
              )
            else
              for (final alert in filtered)
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: _AlertCard(
                    alert: alert,
                    onAcknowledge: () => toggleAcknowledgement(alert),
                  ),
                ),
            const SizedBox(height: 8),
            analytics(alerts),
          ],
        ),
      ),
    );
  }

  Widget pageHeader(bool exists, bool active) {
    final stateColor = exists && active ? success : critical;

    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Live fleet monitoring',
                style: TextStyle(color: muted, fontSize: 11),
              ),
              SizedBox(height: 3),
              Text(
                'Monitor alerts and vehicle health',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: stateColor.withValues(alpha: .10),
            border: Border.all(color: stateColor.withValues(alpha: .35)),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: stateColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                !exists
                    ? 'EV-01 NOT FOUND'
                    : active
                    ? 'EV-01 ACTIVE'
                    : 'EV-01 OFFLINE',
                style: TextStyle(
                  color: stateColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 9),
        OutlinedButton.icon(
          onPressed: () => setState(() {}),
          icon: const Icon(Icons.refresh, size: 15),
          label: const Text('Refresh'),
          style: OutlinedButton.styleFrom(
            foregroundColor: teal,
            side: const BorderSide(color: border),
          ),
        ),
      ],
    );
  }

  Widget summaryCards(
    int criticalCount,
    int warningCount,
    int infoCount,
    int activeVehicles,
  ) {
    final cards = <_SummaryData>[
      _SummaryData(
        'Critical',
        criticalCount,
        'Immediate attention',
        Icons.error_outline,
        critical,
      ),
      _SummaryData(
        'Warning',
        warningCount,
        'Needs attention',
        Icons.warning_amber_rounded,
        warning,
      ),
      _SummaryData(
        'Information',
        infoCount,
        'General updates',
        Icons.info_outline,
        info,
      ),
      _SummaryData(
        'Active',
        activeVehicles,
        'Vehicles reporting active',
        Icons.notifications_active_outlined,
        teal,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 540
            ? 2
            : 1;
        final width = (constraints.maxWidth - (columns - 1) * 10) / columns;

        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final card in cards)
              SizedBox(
                width: width,
                child: _SummaryCard(data: card),
              ),
          ],
        );
      },
    );
  }

  Widget filterBar(List<String> vehicleIds) {
    const filters = ['All', 'Critical', 'Warning', 'Info'];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final filter in filters)
          _FilterChip(
            label: filter == 'Info' ? 'Information' : filter,
            selected: severityFilter == filter,
            color: filter == 'Critical'
                ? critical
                : filter == 'Warning'
                ? warning
                : filter == 'Info'
                ? info
                : teal,
            onTap: () => setState(() => severityFilter = filter),
          ),
        if (!isEvUser)
          SizedBox(
            width: 150,
            child: _DropdownFilter(
              value: vehicleFilter,
              options: ['All Vehicles', ...vehicleIds],
              icon: Icons.directions_car_outlined,
              onChanged: (value) => setState(() => vehicleFilter = value),
            ),
          ),
        SizedBox(
          width: 145,
          child: _DropdownFilter(
            value: statusFilter,
            options: const ['All Status', 'Active', 'Acknowledged'],
            icon: Icons.filter_list,
            onChanged: (value) => setState(() => statusFilter = value),
          ),
        ),
        SizedBox(
          width: 205,
          child: TextField(
            controller: searchController,
            onChanged: (value) => setState(() => searchText = value),
            style: const TextStyle(color: Colors.white, fontSize: 11),
            decoration: InputDecoration(
              hintText: 'Search alerts...',
              hintStyle: const TextStyle(color: muted, fontSize: 11),
              prefixIcon: const Icon(Icons.search, color: muted, size: 17),
              filled: true,
              fillColor: panel,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
                borderSide: const BorderSide(color: border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
                borderSide: const BorderSide(color: teal),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget analytics(List<_AlertItem> alerts) {
    final criticalCount = alerts.where((a) => a.severity == 'Critical').length;
    final warningCount = alerts.where((a) => a.severity == 'Warning').length;
    final infoCount = alerts.where((a) => a.severity == 'Info').length;

    final ids = isEvUser
        ? const ['EV-01']
        : const ['EV-01', 'EV-02', 'EV-03', 'EV-04'];

    final counts = <String, int>{
      for (final id in ids)
        id: alerts.where((alert) => alert.vehicleId == id).length,
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final left = _ChartPanel(
          title: 'Alert Statistics',
          subtitle: 'Current alerts by severity',
          child: _SeverityBars(
            criticalCount: criticalCount,
            warningCount: warningCount,
            infoCount: infoCount,
          ),
        );

        final right = _ChartPanel(
          title: 'Alerts by Vehicle',
          subtitle: 'Distribution across visible vehicles',
          child: _VehicleDonut(counts: counts),
        );

        if (constraints.maxWidth >= 760) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: left),
              const SizedBox(width: 12),
              Expanded(child: right),
            ],
          );
        }

        return Column(children: [left, const SizedBox(height: 12), right]);
      },
    );
  }

  List<_AlertItem> createAlerts(List<_VehicleRecord> records) {
    final result = <_AlertItem>[];

    for (final record in records) {
      if (record.isDemo) {
        addDemoAlerts(record, result);
      } else {
        addLiveAlerts(record, result);
      }
    }

    return result;
  }

  void addDemoAlerts(_VehicleRecord record, List<_AlertItem> alerts) {
    final data = record.data;
    final id = record.id;
    final battery = number(data, const ['batteryPercentage']);
    final temperature = number(data, const ['temperature']);
    final load = number(data, const ['loadKg']);
    final status = (data['status'] ?? '').toString().toLowerCase();

    if (battery != null && battery <= 15) {
      alerts.add(
        makeAlert(
          id: '${id}_battery',
          vehicleId: id,
          title: 'Low Battery Warning',
          message: 'Demo battery charge is below the configured threshold.',
          severity: 'Critical',
          icon: Icons.battery_alert,
          value: '${battery.toStringAsFixed(1)}%',
          isDemo: true,
        ),
      );
    }

    if (temperature != null && temperature >= 40) {
      alerts.add(
        makeAlert(
          id: '${id}_temperature',
          vehicleId: id,
          title: 'High Temperature Alert',
          message: 'Demo temperature is above the configured warning limit.',
          severity: 'Warning',
          icon: Icons.thermostat,
          value: '${temperature.toStringAsFixed(1)} °C',
          isDemo: true,
        ),
      );
    }

    if (load != null && load >= 8 && load <= 10) {
      alerts.add(
        makeAlert(
          id: '${id}_load',
          vehicleId: id,
          title: 'High Load Warning',
          message: 'Demo load is approaching the 10 kg prototype limit.',
          severity: load >= 10 ? 'Critical' : 'Warning',
          icon: Icons.scale_outlined,
          value: '${load.toStringAsFixed(1)} kg',
          isDemo: true,
        ),
      );
    }

    if ((data['chargingStatus'] ?? '').toString().toLowerCase() == 'charging') {
      alerts.add(
        makeAlert(
          id: '${id}_charging',
          vehicleId: id,
          title: 'Charging Started',
          message: 'Demo vehicle is marked as charging.',
          severity: 'Info',
          icon: Icons.power,
          value: 'Charging',
          isDemo: true,
        ),
      );
    }

    if (status == 'offline' || status == 'disconnected') {
      alerts.add(
        makeAlert(
          id: '${id}_offline',
          vehicleId: id,
          title: 'Device Offline',
          message: 'This is a sample demo alert, not a real device alert.',
          severity: 'Info',
          icon: Icons.wifi_off_outlined,
          value: 'Offline',
          isDemo: true,
        ),
      );
    }
  }

  void addLiveAlerts(_VehicleRecord record, List<_AlertItem> alerts) {
    final data = record.data;
    const id = 'EV-01';

    final timestamp = readTimestamp(
      data['lastUpdated'] ?? data['updatedAt'] ?? data['timestamp'],
    );

    final battery = number(data, const [
      'batteryPercentage',
      'batteryPercent',
      'soc',
    ]);

    if (battery != null && battery >= 0 && battery <= 100) {
      if (battery <= 15) {
        alerts.add(
          makeAlert(
            id: '${id}_battery',
            vehicleId: id,
            title: 'Critical Low Battery',
            message:
                'Live battery charge is critically low. Arrange charging before continuing.',
            severity: 'Critical',
            icon: Icons.battery_alert,
            value: '${battery.toStringAsFixed(1)}%',
            timestamp: timestamp,
          ),
        );
      } else if (battery <= 20) {
        alerts.add(
          makeAlert(
            id: '${id}_battery',
            vehicleId: id,
            title: 'Low Battery Warning',
            message: 'Live battery charge is low. Plan a charging stop soon.',
            severity: 'Warning',
            icon: Icons.battery_alert_outlined,
            value: '${battery.toStringAsFixed(1)}%',
            timestamp: timestamp,
          ),
        );
      }
    }

    final temperatures = <double>[];

    for (final key in const [
      'temperature',
      'temperature1',
      'temperature2',
      'temperature3',
      'temperature4',
    ]) {
      final value = number(data, [key]);
      if (value == null) continue;

      if (value < -55 || value > 125 || value == -127) {
        alerts.add(
          makeAlert(
            id: '${id}_${key}_fault',
            vehicleId: id,
            title: 'Temperature Sensor Fault',
            message: 'Live $key reading is invalid. Check sensor wiring.',
            severity: 'Warning',
            icon: Icons.sensors,
            value: '${value.toStringAsFixed(1)} °C',
            timestamp: timestamp,
          ),
        );
      } else {
        temperatures.add(value);
      }
    }

    if (temperatures.isNotEmpty) {
      final maximum = temperatures.reduce((a, b) => a > b ? a : b);

      if (maximum >= 50) {
        alerts.add(
          makeAlert(
            id: '${id}_temperature',
            vehicleId: id,
            title: 'Critical Battery Temperature',
            message:
                'Live temperature reached a critical level. Safely stop and inspect the battery system.',
            severity: 'Critical',
            icon: Icons.thermostat,
            value: '${maximum.toStringAsFixed(1)} °C',
            timestamp: timestamp,
          ),
        );
      } else if (maximum >= 45) {
        alerts.add(
          makeAlert(
            id: '${id}_temperature',
            vehicleId: id,
            title: 'High Temperature Warning',
            message:
                'Live temperature is approaching the configured safety limit.',
            severity: 'Warning',
            icon: Icons.thermostat,
            value: '${maximum.toStringAsFixed(1)} °C',
            timestamp: timestamp,
          ),
        );
      }
    }

    final load = number(data, const ['loadKg', 'loadWeightKg', 'load']);

    if (load != null && load >= 8 && load <= 10) {
      alerts.add(
        makeAlert(
          id: '${id}_load',
          vehicleId: id,
          title: load >= 10 ? 'Load Limit Reached' : 'High Load Warning',
          message:
              'Live load-cell reading is close to the 10 kg prototype limit.',
          severity: load >= 10 ? 'Critical' : 'Warning',
          icon: Icons.scale_outlined,
          value: '${load.toStringAsFixed(1)} kg',
          timestamp: timestamp,
        ),
      );
    }

    // Do not interpret the generic `voltage` field as pack voltage.
    // The prototype may store the buck converter output in that field.
    final packVoltage = number(data, const [
      'batteryPackVoltage',
      'batteryPackVoltageV',
      'packVoltage',
      'packVoltageV',
    ]);

    if (packVoltage != null && packVoltage > 0 && packVoltage <= 10.5) {
      alerts.add(
        makeAlert(
          id: '${id}_pack_voltage',
          vehicleId: id,
          title: packVoltage <= 9.6
              ? 'Critical Battery Voltage'
              : 'Low Battery Voltage',
          message:
              'Live battery pack voltage is low for the 3S Li-ion prototype.',
          severity: packVoltage <= 9.6 ? 'Critical' : 'Warning',
          icon: Icons.battery_alert,
          value: '${packVoltage.toStringAsFixed(2)} V',
          timestamp: timestamp,
        ),
      );
    }

    final charging = (data['chargingStatus'] ?? data['chargeStatus'] ?? '')
        .toString()
        .toLowerCase();

    if (charging == 'charging') {
      alerts.add(
        makeAlert(
          id: '${id}_charging',
          vehicleId: id,
          title: 'Charging Session Active',
          message: 'Live EV-01 telemetry reports an active charging state.',
          severity: 'Info',
          icon: Icons.power,
          value: 'Charging',
          timestamp: timestamp,
        ),
      );
    }

    final status = (data['vehicleStatus'] ?? data['status'] ?? 'Active')
        .toString()
        .toLowerCase();

    if (status.contains('offline') ||
        status.contains('disconnect') ||
        status == 'error' ||
        status == 'fault') {
      alerts.add(
        makeAlert(
          id: '${id}_offline',
          vehicleId: id,
          title: 'EV-01 Device Offline',
          message:
              'Firestore reports EV-01 as $status. Check the ESP32 Wi-Fi connection and telemetry upload.',
          severity: 'Warning',
          icon: Icons.wifi_off_outlined,
          value: status,
          timestamp: timestamp,
        ),
      );
    }

    if (timestamp != null &&
        DateTime.now().difference(timestamp).inMinutes >= 10) {
      alerts.add(
        makeAlert(
          id: '${id}_stale',
          vehicleId: id,
          title: 'Live Telemetry Is Stale',
          message:
              'The latest timestamp is older than 10 minutes. Check the ESP32 connection.',
          severity: 'Warning',
          icon: Icons.cloud_off_outlined,
          value: timeAgo(timestamp),
          timestamp: timestamp,
        ),
      );
    }
  }

  _AlertItem makeAlert({
    required String id,
    required String vehicleId,
    required String title,
    required String message,
    required String severity,
    required IconData icon,
    String? value,
    DateTime? timestamp,
    bool isDemo = false,
  }) {
    final color = severity == 'Critical'
        ? critical
        : severity == 'Warning'
        ? warning
        : info;

    return _AlertItem(
      id: id,
      vehicleId: vehicleId,
      title: title,
      message: message,
      severity: severity,
      icon: icon,
      color: color,
      value: value,
      timestamp: timestamp,
      isDemo: isDemo,
    );
  }

  void toggleAcknowledgement(_AlertItem alert) {
    setState(() {
      if (!acknowledgedIds.add(alert.id)) {
        acknowledgedIds.remove(alert.id);
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          acknowledgedIds.contains(alert.id)
              ? 'Alert acknowledged for this session.'
              : 'Acknowledgement cleared.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  static int sortAlerts(_AlertItem a, _AlertItem b) {
    const order = {'Critical': 0, 'Warning': 1, 'Info': 2};
    final result = (order[a.severity] ?? 3).compareTo(order[b.severity] ?? 3);

    if (result != 0) return result;
    if (a.timestamp == null && b.timestamp == null) return 0;
    if (a.timestamp == null) return 1;
    if (b.timestamp == null) return -1;

    return b.timestamp!.compareTo(a.timestamp!);
  }

  static double? number(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];

      if (value is num && value.toDouble().isFinite) {
        return value.toDouble();
      }

      if (value is String) {
        final parsed = double.tryParse(value.trim());
        if (parsed != null && parsed.isFinite) return parsed;
      }
    }

    return null;
  }

  static DateTime? readTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);

    if (value is int) {
      final ms = value < 1000000000000 ? value * 1000 : value;
      return DateTime.fromMillisecondsSinceEpoch(ms);
    }

    if (value is double) {
      final n = value.toInt();
      final ms = n < 1000000000000 ? n * 1000 : n;
      return DateTime.fromMillisecondsSinceEpoch(ms);
    }

    return null;
  }

  static String timeAgo(DateTime time) {
    final age = DateTime.now().difference(time);

    if (age.isNegative || age.inSeconds < 60) return 'Just now';
    if (age.inMinutes < 60) return '${age.inMinutes} min ago';
    if (age.inHours < 24) return '${age.inHours} hr ago';
    return '${age.inDays} day ago';
  }
}

// EV-02, EV-03 and EV-04 are local demo data only.
// These values are never written to Firestore.
final List<_VehicleRecord> _demoVehicles = <_VehicleRecord>[
  _VehicleRecord(
    id: 'EV-02',
    isDemo: true,
    data: const {
      'status': 'Active',
      'batteryPercentage': 56.0,
      'loadKg': 9.2,
      'temperature': 31.0,
      'chargingStatus': 'Charging',
    },
  ),
  _VehicleRecord(
    id: 'EV-03',
    isDemo: true,
    data: const {
      'status': 'Active',
      'batteryPercentage': 12.4,
      'loadKg': 2.0,
      'temperature': 42.8,
    },
  ),
  _VehicleRecord(
    id: 'EV-04',
    isDemo: true,
    data: const {
      'status': 'Offline',
      'batteryPercentage': 60.0,
      'loadKg': 0.0,
      'temperature': 28.0,
    },
  ),
];

class _VehicleRecord {
  const _VehicleRecord({
    required this.id,
    required this.data,
    required this.isDemo,
  });

  final String id;
  final Map<String, dynamic> data;
  final bool isDemo;

  bool get isActive {
    final status = (data['vehicleStatus'] ?? data['status'] ?? 'Active')
        .toString()
        .toLowerCase();

    return !status.contains('offline') &&
        !status.contains('disconnect') &&
        status != 'error' &&
        status != 'fault';
  }
}

class _AlertItem {
  const _AlertItem({
    required this.id,
    required this.vehicleId,
    required this.title,
    required this.message,
    required this.severity,
    required this.icon,
    required this.color,
    this.value,
    this.timestamp,
    this.isDemo = false,
    this.acknowledged = false,
  });

  final String id;
  final String vehicleId;
  final String title;
  final String message;
  final String severity;
  final IconData icon;
  final Color color;
  final String? value;
  final DateTime? timestamp;
  final bool isDemo;
  final bool acknowledged;

  _AlertItem copyWith({bool? acknowledged}) => _AlertItem(
    id: id,
    vehicleId: vehicleId,
    title: title,
    message: message,
    severity: severity,
    icon: icon,
    color: color,
    value: value,
    timestamp: timestamp,
    isDemo: isDemo,
    acknowledged: acknowledged ?? this.acknowledged,
  );
}

class _SummaryData {
  const _SummaryData(
    this.title,
    this.value,
    this.caption,
    this.icon,
    this.color,
  );

  final String title;
  final int value;
  final String caption;
  final IconData icon;
  final Color color;
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.data});

  final _SummaryData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 14),
      decoration: BoxDecoration(
        color: _AlertsScreenState.panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: data.color.withValues(alpha: .35)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: .13),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(data.icon, color: data.color, size: 21),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${data.value}',
                  style: TextStyle(
                    color: data.color,
                    fontSize: 24,
                    height: 1.0,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  data.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  data.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _AlertsScreenState.muted,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = label == 'All'
        ? Icons.notifications_none
        : label == 'Critical'
        ? Icons.error_outline
        : label == 'Warning'
        ? Icons.warning_amber_rounded
        : Icons.info_outline;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: .12)
              : _AlertsScreenState.panel,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? color : _AlertsScreenState.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? color : const Color(0xFFCBD5E1),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DropdownFilter extends StatelessWidget {
  const _DropdownFilter({
    required this.value,
    required this.options,
    required this.onChanged,
    required this.icon,
  });

  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final safeValue = options.contains(value) ? value : options.first;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: _AlertsScreenState.panel,
        border: Border.all(color: _AlertsScreenState.border),
        borderRadius: BorderRadius.circular(9),
      ),
      child: DropdownButtonFormField<String>(
        initialValue: safeValue,
        isExpanded: true,
        isDense: true,
        dropdownColor: _AlertsScreenState.panel,
        iconEnabledColor: _AlertsScreenState.muted,
        iconSize: 16,
        style: const TextStyle(color: Colors.white, fontSize: 10),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: _AlertsScreenState.muted, size: 14),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 23,
            minHeight: 24,
          ),
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
        ),
        items: options.map((option) {
          return DropdownMenuItem<String>(
            value: option,
            child: Text(option, maxLines: 1, overflow: TextOverflow.ellipsis),
          );
        }).toList(),
        onChanged: (next) {
          if (next != null) {
            onChanged(next);
          }
        },
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.alert, required this.onAcknowledge});

  final _AlertItem alert;
  final VoidCallback onAcknowledge;

  @override
  Widget build(BuildContext context) {
    final acknowledged = alert.acknowledged;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _AlertsScreenState.panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: alert.color.withValues(alpha: .28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 3,
            height: 78,
            decoration: BoxDecoration(
              color: alert.color,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          const SizedBox(width: 11),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: alert.color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(alert.icon, color: alert.color, size: 21),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 7,
                  runSpacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      alert.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    _Tag(
                      text: alert.severity.toUpperCase(),
                      color: alert.color,
                    ),
                    if (alert.isDemo)
                      const _Tag(text: 'DEMO', color: _AlertsScreenState.muted),
                    if (acknowledged)
                      const _Tag(
                        text: 'ACKNOWLEDGED',
                        color: _AlertsScreenState.success,
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  alert.vehicleId,
                  style: const TextStyle(
                    color: _AlertsScreenState.teal,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  alert.message,
                  style: const TextStyle(
                    color: Color(0xFFB7C4D5),
                    fontSize: 10,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 13,
                  runSpacing: 5,
                  children: [
                    if (alert.value != null)
                      _Meta(icon: Icons.analytics_outlined, text: alert.value!),
                    _Meta(
                      icon: Icons.schedule,
                      text: alert.timestamp == null
                          ? (alert.isDemo ? 'Sample data' : 'Live data')
                          : _AlertsScreenState.timeAgo(alert.timestamp!),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Column(
            children: [
              _Tag(
                text: acknowledged ? 'ACKNOWLEDGED' : 'ACTIVE',
                color: acknowledged ? _AlertsScreenState.success : alert.color,
              ),
              const SizedBox(height: 7),
              OutlinedButton.icon(
                onPressed: onAcknowledge,
                icon: Icon(acknowledged ? Icons.undo : Icons.check, size: 13),
                label: Text(acknowledged ? 'Undo' : 'Acknowledge'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: alert.color,
                  side: BorderSide(color: alert.color.withValues(alpha: .55)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .11),
        border: Border.all(color: color.withValues(alpha: .3)),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 8,
          fontWeight: FontWeight.w800,
          letterSpacing: .2,
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _AlertsScreenState.muted, size: 12),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(color: _AlertsScreenState.muted, fontSize: 9),
        ),
      ],
    );
  }
}

class _ChartPanel extends StatelessWidget {
  const _ChartPanel({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _AlertsScreenState.panel,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: _AlertsScreenState.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.insert_chart_outlined,
                color: _AlertsScreenState.teal,
                size: 15,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: _AlertsScreenState.muted,
              fontSize: 9,
            ),
          ),
          const SizedBox(height: 15),
          child,
        ],
      ),
    );
  }
}

class _SeverityBars extends StatelessWidget {
  const _SeverityBars({
    required this.criticalCount,
    required this.warningCount,
    required this.infoCount,
  });

  final int criticalCount;
  final int warningCount;
  final int infoCount;

  @override
  Widget build(BuildContext context) {
    final maximum = [criticalCount, warningCount, infoCount].fold<int>(
      0,
      (runningTotal, value) => runningTotal > value ? runningTotal : value,
    );

    final bars = <_BarData>[
      _BarData('Critical', criticalCount, _AlertsScreenState.critical),
      _BarData('Warning', warningCount, _AlertsScreenState.warning),
      _BarData('Info', infoCount, _AlertsScreenState.info),
    ];

    return Column(
      children: [
        for (final bar in bars)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 60,
                  child: Text(
                    bar.label,
                    style: const TextStyle(
                      color: _AlertsScreenState.muted,
                      fontSize: 10,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                      value: maximum == 0 ? 0 : bar.value / maximum,
                      minHeight: 8,
                      backgroundColor: const Color(0xFF24354A),
                      valueColor: AlwaysStoppedAnimation<Color>(bar.color),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                SizedBox(
                  width: 18,
                  child: Text(
                    '${bar.value}',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BarData {
  const _BarData(this.label, this.value, this.color);

  final String label;
  final int value;
  final Color color;
}

class _VehicleDonut extends StatelessWidget {
  const _VehicleDonut({required this.counts});

  final Map<String, int> counts;

  static const colors = <Color>[
    Color(0xFF27B7FF),
    Color(0xFF00D6B8),
    Color(0xFF9B6BFF),
    Color(0xFFFFA62B),
  ];

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold<int>(
      0,
      (runningTotal, value) => runningTotal + value,
    );
    final entries = counts.entries.toList();

    return Row(
      children: [
        SizedBox(
          width: 112,
          height: 112,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(112, 112),
                painter: _DonutPainter(
                  values: entries.map((entry) => entry.value).toList(),
                  colors: colors,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$total',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Text(
                    'Total Alerts',
                    style: TextStyle(
                      color: _AlertsScreenState.muted,
                      fontSize: 8,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 17),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < entries.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: colors[i % colors.length],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          entries[i].key,
                          style: const TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 10,
                          ),
                        ),
                      ),
                      Text(
                        '${entries[i].value}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.values, required this.colors});

  final List<int> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 8;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = const Color(0xFF24354A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;

    canvas.drawCircle(center, radius, track);

    final total = values.fold<int>(
      0,
      (runningTotal, value) => runningTotal + value,
    );

    if (total == 0) return;

    var start = -1.5707963267948966;

    for (var i = 0; i < values.length; i++) {
      if (values[i] == 0) continue;

      final sweep = 6.283185307179586 * values[i] / total;

      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14;

      canvas.drawArc(rect, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) => true;
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: _AlertsScreenState.warning.withValues(alpha: .08),
        border: Border.all(
          color: _AlertsScreenState.warning.withValues(alpha: .3),
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline,
            color: _AlertsScreenState.warning,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Color(0xFFFFDCA0), fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _AlertsScreenState.panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _AlertsScreenState.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.notifications_none,
            color: _AlertsScreenState.teal,
            size: 30,
          ),
          const SizedBox(height: 9),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _AlertsScreenState.muted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: _AlertsScreenState.teal),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _AlertsScreenState.panel,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _AlertsScreenState.critical.withValues(alpha: .4),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off,
              color: _AlertsScreenState.critical,
              size: 32,
            ),
            const SizedBox(height: 10),
            const Text(
              'Could not load EV-01 from Firestore',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _AlertsScreenState.muted,
                fontSize: 10,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _AlertsScreenState.teal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
