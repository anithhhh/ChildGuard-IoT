
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:web/web.dart' as web;

import 'login_screen.dart';
import 'alerts_screen.dart';
import 'settings_screen.dart';

// ESP32-CAM MJPEG stream
const String cameraStreamUrl = 'http://172.20.10.2:81/stream';

// Register the HTML camera viewer once.
bool cameraViewerRegistered = false;

void registerCameraViewer() {
  if (cameraViewerRegistered) return;

  ui_web.platformViewRegistry.registerViewFactory(
    'childguard-camera-view',
    (int viewId) {
      final image = web.HTMLImageElement()
        ..src = cameraStreamUrl;

      image.style.width = '100%';
      image.style.height = '100%';
      image.style.objectFit = 'contain';
      image.style.backgroundColor = '#222222';

      return image;
    },
  );

  cameraViewerRegistered = true;
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const Color cream = Color(0xFFFFF8EB);
  static const Color brown = Color(0xFFC49A6C);
  static const Color darkBrown = Color(0xFF654B35);

  Future<void> logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  Widget sensorCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(
              icon,
              size: 32,
              color: color,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: darkBrown,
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

  Widget cameraSection() {
    registerCameraViewer();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: brown),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.videocam,
                color: darkBrown,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Live Vehicle Camera',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: darkBrown,
                  ),
                ),
              ),
              Text(
                'LIVE',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: const AspectRatio(
              aspectRatio: 4 / 3,
              child: HtmlElementView(
                viewType: 'childguard-camera-view',
              ),
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'ESP32-CAM live monitoring',
            style: TextStyle(
              fontSize: 12,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DatabaseReference databaseRef =
        FirebaseDatabase.instance.ref('childguard/sensors');

    return Scaffold(
      backgroundColor: cream,

      appBar: AppBar(
        title: const Text('ChildGuard Dashboard'),
        backgroundColor: cream,
        foregroundColor: darkBrown,
        actions: [
          IconButton(
            tooltip: 'Emergency Alerts',
            icon: const Icon(
              Icons.notifications_active_outlined,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AlertsScreen(),
                ),
              );
            },
          ),

          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SettingsScreen(),
                ),
              );
            },
          ),

          IconButton(
            tooltip: 'Log Out',
            icon: const Icon(Icons.logout),
            onPressed: () => logout(context),
          ),
        ],
      ),

      body: StreamBuilder<DatabaseEvent>(
        stream: databaseRef.onValue,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Unable to load sensor data.\n'
                'Please check your Firebase connection.',
                textAlign: TextAlign.center,
              ),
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
              child: Text(
                'No sensor data available yet.',
              ),
            );
          }

          final data = Map<String, dynamic>.from(rawData);

          // Child seat FSR
          final bool childPresent =
              data['child_present'] == true;

          // Driver seat FSR
          final bool driverPresent =
              data['driver_present'] == true;

          // PIR motion sensor
          final bool? motionDetected =
              data['motion'] is bool
                  ? data['motion'] as bool
                  : data['motion_detected'] is bool
                      ? data['motion_detected'] as bool
                      : null;

          // Emergency alert
          final bool alertActive =
              data['alert_active'] == true;

          // BLE key fob
          final String keyStatus =
              data['key_status']?.toString() ??
                  'UNKNOWN';

          final int? keyRssi =
              (data['key_rssi'] as num?)?.toInt();

          // DHT22 temperature
          final double? temperature =
              (data['temperature'] as num?)?.toDouble();

          final String temperatureText =
              temperature == null
                  ? 'No reading'
                  : '${temperature.toStringAsFixed(1)} °C';

          final String keyText =
              keyRssi == null
                  ? keyStatus
                  : '$keyStatus ($keyRssi dBm)';

          final bool keyNear =
              keyStatus.toUpperCase() == 'NEAR';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ChildGuard logo
                Image.asset(
                  'assets/images/childguard_logo.png',
                  height: 100,
                  fit: BoxFit.contain,
                ),

                const SizedBox(height: 12),

                const Text(
                  'Live Vehicle Monitoring',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: darkBrown,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Real-time readings from Firebase',
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 20),

                // Automatic live camera
                cameraSection(),

                const SizedBox(height: 20),

                // Emergency alert indicator
                Card(
                  color: alertActive
                      ? Colors.red.shade100
                      : Colors.green.shade50,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Icon(
                          alertActive
                              ? Icons.warning_amber_rounded
                              : Icons.check_circle_outline,
                          color: alertActive
                              ? Colors.red
                              : Colors.green,
                          size: 32,
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: Text(
                            alertActive
                                ? 'WARNING: CHILD LEFT IN CAR!'
                                : 'No Active Alert',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Child seat
                sensorCard(
                  'Child Seat (FSR)',
                  childPresent
                      ? 'Occupied'
                      : 'Not Occupied',
                  Icons.child_care,
                  childPresent
                      ? Colors.orange
                      : Colors.green,
                ),

                // Driver seat
                sensorCard(
                  'Driver Seat (FSR)',
                  driverPresent
                      ? 'Occupied'
                      : 'Not Occupied',
                  Icons.airline_seat_recline_normal,
                  driverPresent
                      ? Colors.blue
                      : Colors.grey,
                ),

                // Temperature
                sensorCard(
                  'Cabin Temperature',
                  temperatureText,
                  Icons.thermostat,
                  temperature != null &&
                          temperature >= 38
                      ? Colors.red
                      : Colors.orange,
                ),

                // PIR motion
                sensorCard(
                  'PIR Motion Sensor',
                  motionDetected == null
                      ? 'No reading'
                      : motionDetected
                          ? 'Motion Detected'
                          : 'No Motion',
                  Icons.directions_run,
                  motionDetected == true
                      ? Colors.orange
                      : Colors.grey,
                ),

                // BLE key fob
                sensorCard(
                  'BLE Key Fob',
                  keyText,
                  Icons.bluetooth,
                  keyNear
                      ? Colors.blue
                      : Colors.red,
                ),

                const SizedBox(height: 20),

                const Text(
                  'Prototype monitoring dashboard',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}
