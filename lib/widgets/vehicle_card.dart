import 'package:flutter/material.dart';

import '../models/vehicle_model.dart';

class VehicleCard extends StatelessWidget {
  const VehicleCard({super.key, required this.vehicle});

  final VehicleModel vehicle;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF111C2E),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  vehicle.id,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF14B8A6).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    vehicle.status,
                    style: const TextStyle(color: Color(0xFF5EEAD4)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Battery: ${vehicle.batteryPercentage}%',
              style: const TextStyle(color: Color(0xFFCBD5E1)),
            ),
            const SizedBox(height: 6),
            Text(
              'Temperature: ${vehicle.temperature.toStringAsFixed(1)}°C',
              style: const TextStyle(color: Color(0xFFCBD5E1)),
            ),
            const SizedBox(height: 6),
            Text(
              'Load: ${vehicle.load.toStringAsFixed(1)} kg',
              style: const TextStyle(color: Color(0xFFCBD5E1)),
            ),
            const SizedBox(height: 6),
            Text(
              'Location: ${vehicle.locationStatus}',
              style: const TextStyle(color: Color(0xFFCBD5E1)),
            ),
          ],
        ),
      ),
    );
  }
}
