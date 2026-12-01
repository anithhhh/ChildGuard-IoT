
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../services/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const cream = Color(0xFFFFF8EB);
  static const brown = Color(0xFFC49A6C);
  static const darkBrown = Color(0xFF654B35);

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final childController = TextEditingController();
  final ageController = TextEditingController();
  final vehicleController = TextEditingController();
  final plateController = TextEditingController();
  final contactNameController = TextEditingController();
  final contactPhoneController = TextEditingController();

  bool loading = true;
  bool saving = false;
  bool activatingNotifications = false;
  bool notificationsEnabled = true;
  bool pushRegistered = false;

  String? errorMessage;

  DatabaseReference? get userRef {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    return FirebaseDatabase.instance.ref('users/${user.uid}');
  }

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final ref = userRef;

      if (ref == null) {
        throw Exception('Please sign in first.');
      }

      final snapshot = await ref.get();

      if (!mounted) return;

      if (snapshot.value is Map) {
        final data = Map<String, dynamic>.from(
          snapshot.value as Map,
        );

        nameController.text = '${data['fullName'] ?? ''}';
        phoneController.text = '${data['phoneNumber'] ?? ''}';
        childController.text = '${data['childName'] ?? ''}';
        ageController.text = '${data['childAge'] ?? ''}';
        vehicleController.text = '${data['vehicleModel'] ?? ''}';
        plateController.text = '${data['plateNumber'] ?? ''}';
        contactNameController.text =
            '${data['emergencyContactName'] ?? ''}';
        contactPhoneController.text =
            '${data['emergencyContactPhone'] ?? ''}';

        notificationsEnabled =
            data['notificationsEnabled'] != false;

        pushRegistered =
            data['pushRegistered'] == true;
      }

      setState(() {
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        errorMessage = 'Unable to load profile: $e';
      });
    }
  }

  Future<void> saveProfile() async {
    final ref = userRef;

    if (ref == null) {
      showMessage('Please sign in first.');
      return;
    }

    final age = int.tryParse(ageController.text.trim());

    if (age == null || age < 0) {
      showMessage('Please enter a valid child age.');
      return;
    }

    setState(() => saving = true);

    try {
      await ref.update({
        'fullName': nameController.text.trim(),
        'phoneNumber': phoneController.text.trim(),
        'childName': childController.text.trim(),
        'childAge': age,
        'vehicleModel': vehicleController.text.trim(),
        'plateNumber': plateController.text.trim(),
        'emergencyContactName':
            contactNameController.text.trim(),
        'emergencyContactPhone':
            contactPhoneController.text.trim(),
        'notificationsEnabled': notificationsEnabled,
      });

      if (!mounted) return;

      showMessage('Settings saved successfully!');
    } catch (e) {
      if (!mounted) return;
      showMessage('Unable to save settings: $e');
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  Future<void> activatePushNotifications() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage('Please sign in first.');
      return;
    }

    setState(() {
      activatingNotifications = true;
    });

    try {
      // Get FCM token from NotificationService.
      final token =
          await NotificationService.enableNotifications();

      if (!mounted) return;

      if (token == null || token.isEmpty) {
        showMessage(
          'Could not activate push notifications. '
          'Please check notification permission.',
        );
        return;
      }

      // Save the token to the signed-in user's
      // Firebase Realtime Database profile.
      final ref = FirebaseDatabase.instance.ref(
        'users/${user.uid}',
      );

      await ref.update({
        'fcmToken': token,
        'pushRegistered': true,
        'notificationsEnabled': true,
        'pushPlatform': 'web',
        'pushUpdatedAt': ServerValue.timestamp,
      });

      if (!mounted) return;

      setState(() {
        pushRegistered = true;
        notificationsEnabled = true;
      });

      showMessage(
        'Push token saved to Firebase successfully!',
      );
    } catch (e) {
      if (!mounted) return;

      showMessage(
        'Unable to save push registration: $e',
      );
    } finally {
      if (mounted) {
        setState(() {
          activatingNotifications = false;
        });
      }
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 5),
      ),
    );
  }

  Widget field(
    String label,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget heading(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 14),
      child: Row(
        children: [
          Icon(icon, color: darkBrown),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: darkBrown,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    childController.dispose();
    ageController.dispose();
    vehicleController.dispose();
    plateController.dispose();
    contactNameController.dispose();
    contactPhoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: true,
        backgroundColor: cream,
        foregroundColor: darkBrown,
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : errorMessage != null
              ? Center(
                  child: Text(errorMessage!),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.stretch,
                    children: [
                      Image.asset(
                        'assets/images/childguard_logo.png',
                        height: 100,
                        fit: BoxFit.contain,
                      ),

                      heading(
                        'Parent Profile',
                        Icons.person_outline,
                      ),

                      field('Full Name', nameController),

                      field(
                        'Phone Number',
                        phoneController,
                        keyboardType: TextInputType.phone,
                      ),

                      heading(
                        'Child Information',
                        Icons.child_care,
                      ),

                      field('Child Name', childController),

                      field(
                        'Child Age',
                        ageController,
                        keyboardType: TextInputType.number,
                      ),

                      heading(
                        'Vehicle Information',
                        Icons.directions_car_outlined,
                      ),

                      field(
                        'Vehicle Model',
                        vehicleController,
                      ),

                      field(
                        'Plate Number',
                        plateController,
                      ),

                      heading(
                        'Emergency Contact',
                        Icons.contact_phone_outlined,
                      ),

                      field(
                        'Emergency Contact Name',
                        contactNameController,
                      ),

                      field(
                        'Emergency Contact Phone',
                        contactPhoneController,
                        keyboardType: TextInputType.phone,
                      ),

                      heading(
                        'Notification Preferences',
                        Icons.notifications_outlined,
                      ),

                      SwitchListTile(
                        title: const Text(
                          'Enable Notifications',
                        ),
                        subtitle: const Text(
                          'Save your alert notification preference',
                        ),
                        value: notificationsEnabled,
                        activeThumbColor: brown,
                        onChanged: (value) {
                          setState(() {
                            notificationsEnabled = value;
                          });
                        },
                      ),

                      const SizedBox(height: 12),

                      SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: activatingNotifications
                              ? null
                              : activatePushNotifications,
                          icon: activatingNotifications
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.notifications_active,
                                ),
                          label: Text(
                            activatingNotifications
                                ? 'Activating...'
                                : 'Activate Push Notifications',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: brown,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        pushRegistered
                            ? 'Push registration saved. '
                              'Notification delivery testing is still pending.'
                            : 'Tap the button from your '
                              'installed iPhone Home Screen app '
                              'to activate push notifications.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: darkBrown,
                          fontSize: 13,
                        ),
                      ),

                      const SizedBox(height: 24),

                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed:
                              saving ? null : saveProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: brown,
                            foregroundColor: Colors.white,
                          ),
                          child: saving
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Text('Save Changes'),
                        ),
                      ),

                      const SizedBox(height: 25),
                    ],
                  ),
                ),
    );
  }
}
