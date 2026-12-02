import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/ev_sensor_data.dart';
import 'ev_sensor_data_parser.dart';

class EvDataService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<EvSensorData> getSensorStream({String vehicleId = 'EV-01'}) {
    return _firestore.collection('vehicles').doc(vehicleId).snapshots().map((
      snapshot,
    ) {
      return EvSensorDataParser.parse(
        vehicleId: vehicleId,
        exists: snapshot.exists,
        data: snapshot.data(),
      );
    });
  }
}
