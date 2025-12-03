import 'package:chatpal/home_page.dart';
import 'user_data.dart';
import 'complete_profile_page.dart';
import 'notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl_phone_field/intl_phone_field.dart';


class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  String _completePhoneNumber = '';
  bool _isLoading = false;
  String _errorMessage = '';

  String _generatedOTP = '';
  String _enteredOTP = '';
  bool _otpSent = false;

  void _sendOTP() {
    if (_completePhoneNumber.isEmpty) {
      setState(() => _errorMessage = "Please enter a valid phone number");
      return;
    }
    setState(() {
      _errorMessage = '';
      _isLoading = true;
    });
    // Generate a random 6-digit OTP
    _generatedOTP = (100000 + (DateTime.now().millisecondsSinceEpoch % 900000))
        .toString();
    _otpSent = true;
    _isLoading = false;
    // Send OTP via notification
    NotificationService().showOTPNotification(_generatedOTP);
  }

  Future<void> _verifyOTP() async {
    if (_enteredOTP == _generatedOTP) {
      // Store phone number on successful login
      UserData().phoneNumber = _completePhoneNumber;
      // Check if user exists in Firestore
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(_completePhoneNumber)
            .get();

        if (userDoc.exists) {
          // Existing user: go to home
          await NotificationService.getTrustedContact();
          print("✓ App initialized with trusted contact");
          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomePage()),
          );
        } else {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(_completePhoneNumber)
              .collection('settings')
              .doc('preferences')
              .set({
                'font_size': 16,
                'enable_voice_guidance': false,
                'enable_caregiver_mode': false,
                'trusted_contact_1': '',
                'trusted_contact_2': '',
                'enable_cyber_safety_alerts': false,
              });
          // New user: go to CompleteProfilePage
          if (!mounted) return;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  CompleteProfilePage(phoneNumber: _completePhoneNumber),
            ),
          );
        }
      } on FirebaseException catch (fe) {
        // Handle Firestore permission errors specifically
        setState(() {
          if (fe.code == 'permission-denied') {
            _errorMessage =
                'Insufficient permissions to access user data.\nPlease check your Firestore rules or authenticate the user.';
          } else {
            _errorMessage = 'Firestore error: ${fe.message}';
          }
        });
      } catch (e) {
        setState(() {
          _errorMessage = 'Unexpected error: $e';
        });
      }
    } else {
      setState(() {
        _errorMessage = "Invalid OTP. Please try again.";
      });
    }
  }

  void _continueAsGuest() {
    // Clear user data for guest
    UserData().phoneNumber = null;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const Text(
                  "ChatPal Login",
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 30),

                // Phone Input with Country Picker
                IntlPhoneField(
                  decoration: const InputDecoration(
                    labelText: "Phone Number",
                    border: OutlineInputBorder(),
                  ),
                  initialCountryCode: "MY", // Default to Malaysia
                  onChanged: (phone) {
                    _completePhoneNumber = phone.completeNumber;
                  },
                ),

                const SizedBox(height: 10),
                if (_errorMessage.isNotEmpty)
                  Text(
                    _errorMessage,
                    style: const TextStyle(color: Colors.red),
                  ),
                const SizedBox(height: 10),
                _isLoading
                    ? const CircularProgressIndicator()
                    : !_otpSent
                    ? ElevatedButton(
                        onPressed: _sendOTP,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 12,
                          ),
                          minimumSize: const Size(200, 45),
                        ),
                        child: const Text("Send OTP"),
                      )
                    : Column(
                        children: [
                          TextField(
                            decoration: const InputDecoration(
                              labelText: "Enter OTP",
                              border: OutlineInputBorder(),
                            ),
                            keyboardType: TextInputType.number,
                            onChanged: (value) {
                              _enteredOTP = value;
                            },
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: _verifyOTP,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                                vertical: 12,
                              ),
                              minimumSize: const Size(200, 45),
                            ),
                            child: const Text("Verify OTP"),
                          ),
                        ],
                      ),
                const SizedBox(height: 30),
                const Divider(thickness: 1),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _continueAsGuest,
                  child: const Text(
                    "Continue as Guest",
                    style: TextStyle(fontSize: 16),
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
