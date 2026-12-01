
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import 'login_screen.dart';

class RegistrationScreen extends StatefulWidget {
  final String productCode;

  const RegistrationScreen({
    super.key,
    required this.productCode,
  });

  @override
  State<RegistrationScreen> createState() =>
      _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final childNameController = TextEditingController();
  final childAgeController = TextEditingController();
  final vehicleController = TextEditingController();
  final plateController = TextEditingController();
  final sensorController = TextEditingController();

  bool isLoading = false;
  bool hidePassword = true;
  bool agreeToTerms = false;

  static const cream = Color(0xFFFFF8EB);
  static const brown = Color(0xFFC49A6C);
  static const darkBrown = Color(0xFF654B35);

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    childNameController.dispose();
    childAgeController.dispose();
    vehicleController.dispose();
    plateController.dispose();
    sensorController.dispose();
    super.dispose();
  }

  Future<void> registerParent() async {
    if (!formKey.currentState!.validate()) return;

    if (!agreeToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please agree to the Terms of Service and Privacy Policy.',
          ),
        ),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final auth = FirebaseAuth.instance;
      final database = FirebaseDatabase.instance.ref();

      final productRef =
          database.child('products').child(widget.productCode);

      final productSnapshot = await productRef.get();

      if (!productSnapshot.exists ||
          productSnapshot.value is! Map ||
          (productSnapshot.value as Map)['registered'] != false) {
        throw Exception('This product is unavailable.');
      }

      final email = emailController.text.trim();
      final password = passwordController.text;

      final currentUser = auth.currentUser;

      UserCredential credential;

      if (currentUser != null && currentUser.isAnonymous) {
        // Upgrade anonymous Firebase account
        final emailCredential = EmailAuthProvider.credential(
          email: email,
          password: password,
        );

        credential =
            await currentUser.linkWithCredential(emailCredential);
      } else if (currentUser == null) {
        credential = await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        throw Exception(
          'Please sign out of your existing account before registering.',
        );
      }

      final user = credential.user!;

      await user.updateDisplayName(nameController.text.trim());

      await database.child('users').child(user.uid).set({
        'fullName': nameController.text.trim(),
        'email': email,
        'phoneNumber': phoneController.text.trim(),
        'childName': childNameController.text.trim(),
        'childAge': int.parse(childAgeController.text.trim()),
        'vehicleModel': vehicleController.text.trim(),
        'plateNumber': plateController.text.trim(),
        'sensorId': sensorController.text.trim(),
        'productCode': widget.productCode,
        'createdAt': ServerValue.timestamp,
      });

      // Product ownership is not updated here.
      // A secure server-side claim function is required.

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.green,
          content: Text('Account created successfully!'),
        ),
      );

      await auth.signOut();

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const LoginScreen(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      String errorMessage = e.message ?? 'Registration failed.';

      if (e.code == 'email-already-in-use' ||
          e.code == 'credential-already-in-use') {
        errorMessage = 'This email is already registered.';
      } else if (e.code == 'weak-password') {
        errorMessage = 'Please use a stronger password.';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'Please enter a valid email address.';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registration failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Widget buildField(
    String label,
    TextEditingController controller, {
    bool password = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        obscureText: password && hidePassword,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          suffixIcon: password
              ? IconButton(
                  icon: Icon(
                    hidePassword
                        ? Icons.visibility_off
                        : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      hidePassword = !hidePassword;
                    });
                  },
                )
              : null,
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Please enter $label';
          }

          if (keyboardType == TextInputType.emailAddress &&
              !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                  .hasMatch(value.trim())) {
            return 'Please enter a valid email';
          }

          if (password && value.length < 6) {
            return 'Password must contain at least 6 characters';
          }

          if (controller == confirmPasswordController &&
              value != passwordController.text) {
            return 'Passwords do not match';
          }

          if (controller == childAgeController &&
              (int.tryParse(value.trim()) == null ||
                  int.parse(value.trim()) < 0)) {
            return 'Please enter a valid age';
          }

          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('Registration'),
        centerTitle: true,
        backgroundColor: cream,
        foregroundColor: darkBrown,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Image.asset(
                  'assets/images/childguard_logo.png',
                  width: 200,
                  height: 160,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Create Account',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: darkBrown,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sign up to start monitoring your child safely.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 15),
                Text(
                  'Product Code: ${widget.productCode}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: darkBrown,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 25),
                buildField('Full Name', nameController),
                buildField(
                  'Email Address',
                  emailController,
                  keyboardType: TextInputType.emailAddress,
                ),
                buildField(
                  'Phone Number',
                  phoneController,
                  keyboardType: TextInputType.phone,
                ),
                buildField(
                  'Password',
                  passwordController,
                  password: true,
                ),
                buildField(
                  'Confirm Password',
                  confirmPasswordController,
                  password: true,
                ),
                buildField('Child Name', childNameController),
                buildField(
                  'Child Age',
                  childAgeController,
                  keyboardType: TextInputType.number,
                ),
                buildField('Vehicle Model', vehicleController),
                buildField('Plate Number', plateController),
                buildField('Sensor ID', sensorController),
                CheckboxListTile(
                  value: agreeToTerms,
                  activeColor: brown,
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'I agree to the Terms of Service and Privacy Policy.',
                    style: TextStyle(fontSize: 13),
                  ),
                  onChanged: (value) {
                    setState(() {
                      agreeToTerms = value ?? false;
                    });
                  },
                ),
                const SizedBox(height: 15),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : registerParent,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: brown,
                      foregroundColor: Colors.white,
                    ),
                    child: isLoading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : const Text('Create Account'),
                  ),
                ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'Already have an account? Sign In',
                    style: TextStyle(color: darkBrown),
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
