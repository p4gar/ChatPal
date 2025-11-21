import 'package:chatpal/edit_profile_page.dart';
import 'package:chatpal/learning_page.dart';
import 'package:chatpal/login_page.dart';
import 'package:chatpal/profile_icon_button.dart';
import 'package:chatpal/user_data.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:chatpal/notification_service.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:chatpal/speech_page.dart';
import 'package:chatpal/home_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'app_theme.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  double _fontSize = 16.0;
  bool _ttsEnabled = false;
  bool _caregiverMode = false;
  bool _alertsEnabled = false;
  String _trustedContact1 = '';
  String _trustedContact2 = '';
  bool _isLoading = true;
  String _errorMessage = '';

  late TextEditingController _contact1Controller;
  late TextEditingController _contact2Controller;

  // Platform channels for notification access & events
  static const MethodChannel _methodChannel = MethodChannel('chatpal/notifications_method');
  static const EventChannel _eventChannel = EventChannel('chatpal/notifications');
  StreamSubscription? _notifSubscription;

  @override
  void initState() {
    super.initState();
    _contact1Controller = TextEditingController();
    _contact2Controller = TextEditingController();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final phoneNumber = UserData().phoneNumber;
    if (phoneNumber == null || phoneNumber.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'User phone number not found.';
      });
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(phoneNumber)
          .collection('settings')
          .doc('preferences')
          .get();

      if (doc.exists) {
        setState(() {
          _fontSize = (doc['font_size'] ?? 16).toDouble();
          _ttsEnabled = doc['enable_voice_guidance'] ?? false;
          _caregiverMode = doc['enable_caregiver_mode'] ?? false;
          _alertsEnabled = doc['enable_cyber_safety_alerts'] ?? false;
          _trustedContact1 = doc['trusted_contact_1'] ?? '';
          _trustedContact2 = doc['trusted_contact_2'] ?? '';
          _contact1Controller.text = _trustedContact1;
          _contact2Controller.text = _trustedContact2;
          _isLoading = false;
        });
        // Update the global AppTheme with loaded font size
        if (mounted && context.mounted) {
          context.read<AppTheme>().setFontSize(_fontSize);
        }
      } else {
        setState(() => _isLoading = false);
      }
    } on FirebaseException catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.code == 'permission-denied'
            ? 'Insufficient permissions to load settings.'
            : 'Error loading settings: ${e.message}';
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Unexpected error: $e';
      });
    }
  }

  Future<void> _saveSettings() async {
    final phoneNumber = UserData().phoneNumber;
    if (phoneNumber == null || phoneNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User phone number not found.')),
      );
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(phoneNumber)
          .collection('settings')
          .doc('preferences')
          .set({
        'font_size': _fontSize.toInt(),
        'enable_voice_guidance': _ttsEnabled,
        'enable_caregiver_mode': _caregiverMode,
        'trusted_contact_1': _trustedContact1,
        'trusted_contact_2': _trustedContact2,
        'enable_cyber_safety_alerts': _alertsEnabled,
      });

      // Update the global AppTheme provider to notify all listeners
      if (!mounted) return;
      context.read<AppTheme>().setFontSize(_fontSize);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings saved successfully!')),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.code == 'permission-denied'
                ? 'Insufficient permissions to save settings.'
                : 'Error saving settings: ${e.message}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unexpected error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("Settings"),
          centerTitle: true,
          actions: [
            ProfileIconButton(),
          ],
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
        centerTitle: true,
        actions: [
          ProfileIconButton(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_errorMessage.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  border: Border.all(color: Colors.red),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _errorMessage,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            ),
          // Accessibility Section
          const Text(
            "Accessibility Settings",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ListTile(
            title: const Text("Font Size"),
            subtitle: Slider(
              value: _fontSize,
              min: 14,
              max: 30,
              divisions: 8,
              label: _fontSize.toStringAsFixed(0),
              onChanged: (val) {
                setState(() => _fontSize = val);
              },
            ),
          ),
          SwitchListTile(
            title: const Text("Enable Voice Guidance"),
            subtitle: const Text("Reads text aloud for easier understanding"),
            value: _ttsEnabled,
            onChanged: (val) {
              setState(() => _ttsEnabled = val);
            },
          ),

          const Divider(height: 30),

          // Account Settings
          const Text(
            "Account Settings",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text("Edit Profile"),
            subtitle: const Text("Name, email, and personal info"),
            onTap: () {
              // Navigate to Profile Page
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => EditProfilePage(phoneNumber: UserData().phoneNumber)),
              );
            },
          ),

          const Divider(height: 30),

          // Caregiver Mode
          const Text(
            "Caregiver Mode",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            title: const Text("Enable Caregiver Mode"),
            subtitle: const Text("Allow a trusted person to assist remotely"),
            value: _caregiverMode,
            onChanged: (val) {
              setState(() => _caregiverMode = val);
            },
          ),
          if (_caregiverMode)
            Column(
              children: [
                TextField(
                  controller: _contact1Controller,
                  decoration: const InputDecoration(
                    labelText: "Trusted Contact #1",
                    hintText: "Enter phone number",
                    prefixIcon: Icon(Icons.phone),
                  ),
                  keyboardType: TextInputType.phone,
                  onChanged: (val) => _trustedContact1 = val,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _contact2Controller,
                  decoration: const InputDecoration(
                    labelText: "Trusted Contact #2 (optional)",
                    hintText: "Enter phone number",
                    prefixIcon: Icon(Icons.phone),
                  ),
                  keyboardType: TextInputType.phone,
                  onChanged: (val) => _trustedContact2 = val,
                ),
              ],
            ),

          const Divider(height: 30),

          // Notifications / Security
          const Text(
            "Safety & Notifications",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SwitchListTile(
            title: const Text("Enable Cyber Safety Alerts"),
            subtitle: const Text(
              "Warn when suspicious websites or links appear",
            ),
            value: _alertsEnabled,
            onChanged: (val) async {
              // toggle local state
              setState(() => _alertsEnabled = val);

              if (val) {
                // Open Android notification access settings so user can grant listener permission
                try {
                  await _methodChannel.invokeMethod('openNotificationSettings');
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not open settings: $e')),
                  );
                }

                // Subscribe to native notification events (if not already)
                _notifSubscription ??= _eventChannel.receiveBroadcastStream().listen((event) {
                  if (event == null) return;
                  final text = event.toString();

                  // Send a local notification so the user sees it even when the app is backgrounded
                  NotificationService().showAlertNotification(
                    title: 'Suspicious notification detected',
                    body: text.length > 200 ? text.substring(0, 200) + '…' : text,
                    payload: text,
                  );

                  // Also show an in-app SnackBar when the user is in Settings
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(text)),
                  );
                }, onError: (err) {
                  // ignore: avoid_print
                  print('Notification stream error: $err');
                });
              } else {
                // stop listening
                try {
                  await _notifSubscription?.cancel();
                } catch (_) {}
                _notifSubscription = null;
              }
            },
          ),

          const Divider(height: 30),

          // Save Settings Button
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              padding: const EdgeInsets.all(16),
            ),
            icon: const Icon(Icons.save),
            label: const Text("Save Settings"),
            onPressed: _saveSettings,
          ),

          const SizedBox(height: 10),

          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              padding: const EdgeInsets.all(16),
            ),
            icon: const Icon(Icons.logout),
            label: const Text("Sign Out"),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text("Confirm Sign Out"),
                  content: const Text("Are you sure you want to sign out?"),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context), // Close dialog
                      child: const Text("Cancel"),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                      ),
                      onPressed: () {
                        Navigator.pop(context); // Close dialog
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("You have signed out successfully."),
                          ),
                        );

                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginPage()),
                        );
                      },
                      child: const Text("Sign Out"),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),

      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(8.0),
        child: GNav(
          gap: 8,
          selectedIndex: 3, // new tab index
          onTabChange: (index) {
            if (index == 0) {
              Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  pageBuilder: (_, __, ___) => const HomePage(),
                  transitionDuration: Duration.zero,
                ),
              );
            } else if (index == 1) {
              Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  pageBuilder: (_, __, ___) => const SpeechPage(),
                  transitionDuration: Duration.zero,
                ),
              );
            } else if (index == 2) {
              Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  pageBuilder: (_, __, ___) => const LearningPage(),
                  transitionDuration: Duration.zero,
                ),
              );
            }
          },
          tabs: const [
            GButton(icon: Icons.home, text: 'Home'),
            GButton(icon: Icons.mic, text: 'Speak'),
            GButton(icon: Icons.school, text: 'Learn'),
            GButton(icon: Icons.settings, text: 'Settings'),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _contact1Controller.dispose();
    _contact2Controller.dispose();
    _notifSubscription?.cancel();
    super.dispose();
  }
}
