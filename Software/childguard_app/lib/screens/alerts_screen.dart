
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  static const cream = Color(0xFFFFF8EB);
  static const brown = Color(0xFFC49A6C);
  static const darkBrown = Color(0xFF654B35);

  @override
  Widget build(BuildContext context) {
    final databaseRef = FirebaseDatabase.instance.ref('childguard');

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('Emergency Alerts'),
        centerTitle: true,
        backgroundColor: cream,
        foregroundColor: darkBrown,
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: databaseRef.onValue,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load alerts from Firebase.'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final rawData = snapshot.data!.snapshot.value;

          if (rawData is! Map) {
            return const Center(
              child: Text('No alert information available.'),
            );
          }

          final data = Map<String, dynamic>.from(rawData);

          final alertActive = data['alertActive'] == true;
          final childPresent = data['childPresent'] == true;
          final driverPresent = data['driverPresent'] == true;
          final keyFobConnected = data['keyFobConnected'] == true;
          final motionDetected = data['motionDetected'] == true;

          final temperature =
              (data['temperature'] as num?)?.toDouble();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Image.asset(
                  'assets/images/childguard_logo.png',
                  height: 110,
                  fit: BoxFit.contain,
                ),

                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: alertActive
                        ? Colors.red.shade100
                        : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        alertActive
                            ? Icons.warning_amber_rounded
                            : Icons.check_circle_outline,
                        size: 55,
                        color: alertActive
                            ? Colors.red
                            : Colors.green,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        alertActive
                            ? 'CHILD SAFETY ALERT!'
                            : 'No Active Emergency',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: alertActive
                              ? Colors.red.shade800
                              : darkBrown,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        alertActive
                            ? 'A potential child safety risk has been detected. '
                              'Please check the vehicle immediately.'
                            : 'ChildGuard has not reported an active alert.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                const Text(
                  'Current Vehicle Status',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: darkBrown,
                  ),
                ),

                const SizedBox(height: 12),

                statusTile(
                  'Child Seat',
                  childPresent ? 'Occupied' : 'Not Occupied',
                  Icons.child_care,
                ),

                statusTile(
                  'Driver Seat',
                  driverPresent ? 'Occupied' : 'Not Occupied',
                  Icons.airline_seat_recline_normal,
                ),

                statusTile(
                  'Cabin Temperature',
                  temperature == null
                      ? 'No reading'
                      : '${temperature.toStringAsFixed(1)} °C',
                  Icons.thermostat,
                ),

                statusTile(
                  'PIR Motion',
                  motionDetected ? 'Motion Detected' : 'No Motion',
                  Icons.directions_run,
                ),

                statusTile(
                  'BLE Key Fob',
                  keyFobConnected ? 'Connected' : 'Disconnected',
                  Icons.bluetooth,
                ),

                const SizedBox(height: 25),

                const Text(
                  'Emergency Assistance',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: darkBrown,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'If a child may be in danger, check the vehicle '
                  'immediately and contact emergency services if needed.',
                ),

                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: brown),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.call, color: darkBrown),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Emergency contact calling will be added '
                          'after contacts are configured in Settings.',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                const Text(
                  'Alert History',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: darkBrown,
                  ),
                ),

                const SizedBox(height: 10),

                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'No alert history recorded yet. '
                      'We will connect this section to Firebase alert logs.',
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget statusTile(String title, String value, IconData icon) {
    return Card(
      color: Colors.white,
      child: ListTile(
        leading: Icon(icon, color: brown),
        title: Text(title),
        subtitle: Text(value),
      ),
    );
  }
}
