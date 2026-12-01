import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'screens/qr_scan_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const ChildGuardApp());
}

const cream = Color(0xFFFFF8EB);
const brown = Color(0xFFC49A6C);
const darkBrown = Color(0xFF654B35);

class ChildGuardApp extends StatelessWidget {
  const ChildGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ChildGuard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(seedColor: brown),
        appBarTheme: const AppBarTheme(
          backgroundColor: cream,
          foregroundColor: darkBrown,
          centerTitle: true,
        ),
      ),
      home: const QRScanScreen(),
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int selectedPage = 0;
  bool demoAlert = false;
  bool notificationsEnabled = true;

  @override
  Widget build(BuildContext context) {
    final pages = [
      buildHomePage(),
      buildAlertsPage(),
      buildSettingsPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ChildGuard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: pages[selectedPage],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedPage,
        selectedItemColor: darkBrown,
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        onTap: (index) {
          setState(() {
            selectedPage = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications_outlined),
            label: 'Alerts',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Widget buildHomePage() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Welcome to ChildGuard',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: darkBrown,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Child Left in Car Detection System',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 22),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: demoAlert ? Colors.red.shade700 : brown,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'System Status',
                style: TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 8),
              Text(
                demoAlert ? 'CHILD SAFETY ALERT' : 'DEMO MONITORING',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),
        const Text(
          'Sensor Monitoring',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),

        const SensorCard(
          icon: Icons.person_outline,
          title: 'Driver Seat',
          value: 'Occupied',
        ),
        const SensorCard(
          icon: Icons.child_care,
          title: 'Child Seat',
          value: 'Occupied',
        ),
        const SensorCard(
          icon: Icons.thermostat,
          title: 'Temperature',
          value: '33.5 °C',
        ),
        const SensorCard(
          icon: Icons.directions_run,
          title: 'PIR Motion',
          value: 'Detected',
        ),

        const SizedBox(height: 16),

        ElevatedButton.icon(
          onPressed: () {
            setState(() {
              demoAlert = !demoAlert;
            });
          },
          icon: Icon(
            demoAlert ? Icons.check_circle : Icons.warning_amber,
          ),
          label: Text(
            demoAlert ? 'Clear Demo Alert' : 'Simulate Child Alert',
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: demoAlert ? brown : darkBrown,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.all(15),
          ),
        ),

        const SizedBox(height: 15),
        const Center(
          child: Text(
            'DEMO MODE - ESP32 not connected',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget buildAlertsPage() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Emergency Alerts',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: darkBrown,
          ),
        ),
        const SizedBox(height: 8),
        const Text('Monitor child safety warnings here.'),
        const SizedBox(height: 25),

        if (demoAlert)
          Card(
            color: Colors.red.shade50,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.red,
                    size: 55,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'CHILD LEFT IN VEHICLE!',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Potential unattended child detected. '
                    'Check the vehicle immediately.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        demoAlert = false;
                      });
                    },
                    child: const Text('Clear Demo Alert'),
                  ),
                ],
              ),
            ),
          )
        else
          const Card(
            color: Colors.white,
            child: Padding(
              padding: EdgeInsets.all(30),
              child: Column(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    color: Colors.green,
                    size: 55,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'No active demo alerts',
                    style: TextStyle(fontSize: 17),
                  ),
                ],
              ),
            ),
          ),

        const SizedBox(height: 20),
        const Text(
          'Demo only - no real alerts received yet.',
          style: TextStyle(color: Colors.grey),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget buildSettingsPage() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Settings',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: darkBrown,
          ),
        ),
        const SizedBox(height: 20),

        const Card(
          color: Colors.white,
          child: ListTile(
            leading: Icon(Icons.memory, color: brown),
            title: Text('Main Controller'),
            subtitle: Text('ESP32 - Not connected'),
          ),
        ),

        const Card(
          color: Colors.white,
          child: ListTile(
            leading: Icon(Icons.bluetooth, color: brown),
            title: Text('BLE Key Fob'),
            subtitle: Text('ESP32-C3 - Not connected'),
          ),
        ),

        Card(
          color: Colors.white,
          child: SwitchListTile(
            title: const Text('Notifications'),
            subtitle: const Text('Demo preference only'),
            secondary: const Icon(
              Icons.notifications,
              color: brown,
            ),
            value: notificationsEnabled,
            onChanged: (value) {
              setState(() {
                notificationsEnabled = value;
              });
            },
          ),
        ),

        const SizedBox(height: 20),
        const Center(
          child: Text(
            'ChildGuard',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      ],
    );
  }
}

class SensorCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const SensorCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: brown, size: 30),
        title: Text(title),
        subtitle: Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: darkBrown,
          ),
        ),
      ),
    );
  }
}
