
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'registration_screen.dart';

class QRScanScreen extends StatefulWidget {
  const QRScanScreen({super.key});

  @override
  State<QRScanScreen> createState() => _QRScanScreenState();
}

class _QRScanScreenState extends State<QRScanScreen> {
  static const Color cream = Color(0xFFFFF8EB);
  static const Color brown = Color(0xFFC49A6C);
  static const Color darkBrown = Color(0xFF654B35);

  final MobileScannerController scannerController =
      MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: [BarcodeFormat.qrCode],
  );

  final TextEditingController deviceController =
      TextEditingController();

  bool isChecking = false;
  bool deviceVerified = false;
  String message = '';

  Future<void> verifyDevice(String code) async {
    if (isChecking || deviceVerified) return;

    final String deviceId = code.trim().toUpperCase();

    if (!RegExp(r'^CG-[A-Z0-9-]+$').hasMatch(deviceId)) {
      setState(() {
        message = 'Invalid ChildGuard device code.';
      });
      return;
    }

    setState(() {
      isChecking = true;
      message = 'Checking device in Firebase...';
    });

    try {
      final FirebaseAuth auth = FirebaseAuth.instance;

      // Sign in anonymously before verifying the product
      if (auth.currentUser == null) {
        await auth.signInAnonymously();
      }

      final DatabaseReference productRef =
          FirebaseDatabase.instance.ref('products/$deviceId');

      final DataSnapshot snapshot = await productRef.get();

      if (!mounted) return;

      if (!snapshot.exists) {
        setState(() {
          message = 'Device not found. Please try again.';
        });
        return;
      }

      final dynamic data = snapshot.value;

      if (data is! Map) {
        setState(() {
          message = 'Invalid product information.';
        });
        return;
      }

      final dynamic registered = data['registered'];

      if (registered == true) {
        setState(() {
          message = 'This ChildGuard device is already registered.';
        });
        return;
      }

      if (registered != false) {
        setState(() {
          message = 'Device registration status is invalid.';
        });
        return;
      }

      setState(() {
        deviceVerified = true;
        message = 'Device verified successfully!';
      });

      await scannerController.stop();

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => RegistrationScreen(
            productCode: deviceId,
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        message = 'Authentication error: ${e.message ?? e.code}';
      });
    } on FirebaseException catch (e) {
      if (!mounted) return;

      setState(() {
        message = 'Firebase error: ${e.message ?? e.code}';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        message = 'Unable to verify device. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          isChecking = false;
        });
      }
    }
  }

  void onDetect(BarcodeCapture capture) {
    if (isChecking || deviceVerified) return;

    for (final Barcode barcode in capture.barcodes) {
      final String? code = barcode.rawValue;

      if (code != null && code.isNotEmpty) {
        verifyDevice(code);
        break;
      }
    }
  }

  @override
  void dispose() {
    scannerController.dispose();
    deviceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: cream,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'ChildGuard',
          style: TextStyle(
            color: darkBrown,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Original ChildGuard logo
                Image.asset(
                  'assets/images/childguard_logo.png',
                  width: 180,
                  height: 130,
                  fit: BoxFit.contain,
                ),

                const SizedBox(height: 15),

                const Text(
                  'Register Your Device',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: darkBrown,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Scan the QR code on your ChildGuard '
                  'device to get started.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: darkBrown,
                  ),
                ),

                const SizedBox(height: 25),

                // QR scanner camera
                Container(
                  height: 280,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: brown,
                      width: 4,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      MobileScanner(
                        controller: scannerController,
                        onDetect: onDetect,
                        errorBuilder: (context, error) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: Text(
                                'Camera unavailable. '
                                'Please allow camera access '
                                'or enter your device code manually.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      IgnorePointer(
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: brown,
                              width: 3,
                            ),
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),

                      if (isChecking)
                        Positioned.fill(
                          child: Container(
                            color: Colors.black54,
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: brown,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 15),

                const Text(
                  'Position the QR code inside the frame',
                  style: TextStyle(color: darkBrown),
                ),

                const SizedBox(height: 25),

                const Text(
                  'Or enter your device code manually',
                  style: TextStyle(
                    color: darkBrown,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 12),

                TextField(
                  controller: deviceController,
                  textCapitalization: TextCapitalization.characters,
                  enabled: !isChecking && !deviceVerified,
                  decoration: InputDecoration(
                    hintText: 'Example: CG-001',
                    prefixIcon: const Icon(
                      Icons.qr_code,
                      color: brown,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: brown,
                        width: 2,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isChecking || deviceVerified
                        ? null
                        : () => verifyDevice(deviceController.text),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: brown,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isChecking
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Verify Device',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 15),

                if (message.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: deviceVerified
                          ? Colors.green.shade50
                          : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: deviceVerified
                            ? Colors.green.shade800
                            : darkBrown,
                        fontSize: 14,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
