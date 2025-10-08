import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:chatpal/speech_page.dart';
import 'package:chatpal/home_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  double _fontSize = 16.0;
  bool _ttsEnabled = false;
  bool _darkMode = false;
  bool _caregiverMode = false;
  bool _alertsEnabled = true;
  String _trustedContact1 = '';
  String _trustedContact2 = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Settings"), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
              label: "${_fontSize.toStringAsFixed(0)}",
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
            onChanged: (val) {
              setState(() => _alertsEnabled = val);
            },
          ),
          SwitchListTile(
            title: const Text("Dark Mode"),
            value: _darkMode,
            onChanged: (val) {
              setState(() => _darkMode = val);
            },
          ),

          const SizedBox(height: 30),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              padding: const EdgeInsets.all(16),
            ),
            onPressed: () {
              // Sign out / reset logic
            },
            icon: const Icon(Icons.logout),
            label: const Text("Sign Out"),
          ),
        ],
      ),

      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Container(
          child: GNav(
            gap: 8,
            selectedIndex: 0, // Set this to 0 for Home page
            onTabChange: (index) {
              if (index == 0) {
                Navigator.pushReplacement(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (context, animation1, animation2) =>
                        const HomePage(),
                    transitionDuration: Duration.zero,
                    reverseTransitionDuration: Duration.zero,
                  ),
                );
              } else if (index == 1) {
                Navigator.pushReplacement(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (context, animation1, animation2) =>
                        const SpeechPage(),
                    transitionDuration: Duration.zero,
                    reverseTransitionDuration: Duration.zero,
                  ),
                );
              } else if (index == 2) {
                // Navigate to Settings
                // Navigator.pushReplacement(
                //   context,
                //   PageRouteBuilder(
                //     pageBuilder: (context, animation1, animation2) =>
                //         const SettingsPage(),
                //     transitionDuration: Duration.zero,
                //     reverseTransitionDuration: Duration.zero,
                //   ),
                // );
              }
            },
            tabs: const [
              GButton(icon: Icons.home, text: 'Home'),
              GButton(icon: Icons.mic, text: 'Speak'),
              GButton(icon: Icons.settings, text: 'Settings'),
            ],
          ),
        ),
      ),
    );
  }
}
