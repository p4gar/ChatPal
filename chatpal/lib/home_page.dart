import 'package:chatpal/learning_page.dart';
import 'package:chatpal/scam_check_page.dart';
import 'package:chatpal/settings_page.dart';
import 'package:chatpal/speech_page.dart';
import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'profile_icon_button.dart';
import 'package:provider/provider.dart';
import 'app_theme.dart';
import 'package:flutter/services.dart';
import 'dart:math';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<String> _tips = [];
  String _currentTip = 'Keep your device and apps updated for better security!';
  bool _tipsLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadTips();
  }

  Future<void> _loadTips() async {
    try {
      final tipsText = await rootBundle.loadString('assets/homepage_tips.txt');
      final lines = tipsText.split('\n');

      // Filter out empty lines and the header
      _tips = lines
          .where(
            (line) => line.trim().isNotEmpty && !line.contains('Helpful Tips'),
          )
          .map((line) => line.trim())
          .toList();

      if (_tips.isNotEmpty) {
        setState(() {
          _currentTip = _tips[Random().nextInt(_tips.length)];
          _tipsLoaded = true;
        });
      }
    } catch (e) {
      debugPrint('Error loading tips: $e');
      setState(() {
        _currentTip = 'Keep your device and apps updated for better security!';
        _tipsLoaded = true;
      });
    }
  }

  void _showNextTip() {
    if (_tips.isNotEmpty) {
      setState(() {
        _currentTip = _tips[Random().nextInt(_tips.length)];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final appTheme = context.watch<AppTheme>();

    return Scaffold(
      appBar: AppBar(
        title: Text("ChatPal", style: appTheme.titleStyle),
        centerTitle: true,
        actions: [ProfileIconButton()],
      ),

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),

              Text(
                "👋 Welcome to ChatPal!",
                textAlign: TextAlign.center,
                style: appTheme.titleStyle,
              ),
              const SizedBox(height: 10),
              Text(
                "Your friendly assistant to help you learn and explore technology easily.",
                textAlign: TextAlign.center,
                style: appTheme.bodyStyle,
              ),

              const SizedBox(height: 30),

              // 2x2 Grid of Feature Buttons
              Expanded(
                child: GridView.count(
                  shrinkWrap: true,
                  crossAxisCount: 2,
                  mainAxisSpacing: 20,
                  crossAxisSpacing: 20,
                  childAspectRatio: 1.0,
                  children: [
                    // Speak
                    _buildFeatureButton(
                      icon: Icons.mic,
                      color: Colors.blueAccent,
                      label: "Speak",
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          PageRouteBuilder(
                            pageBuilder: (_, __, ___) => const SpeechPage(),
                            transitionDuration: Duration.zero,
                          ),
                        );
                      },
                    ),
                
                    // Learn
                    _buildFeatureButton(
                      icon: Icons.lightbulb,
                      color: Colors.orangeAccent,
                      label: "Learn",
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          PageRouteBuilder(
                            pageBuilder: (_, __, ___) => const LearningPage(),
                            transitionDuration: Duration.zero,
                          ),
                        );
                      },
                    ),
                
                    // Scam Detection (placeholder)
                    _buildFeatureButton(
                      icon: Icons.warning_amber_rounded,
                      color: Colors.redAccent,
                      label: "Scam Check",
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ScamCheckPage(),
                          ),
                        );
                      },
                    ),
                
                    // Settings
                    _buildFeatureButton(
                      icon: Icons.settings,
                      color: Colors.grey,
                      label: "Settings",
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          PageRouteBuilder(
                            pageBuilder: (_, __, ___) => const SettingsPage(),
                            transitionDuration: Duration.zero,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              SizedBox(height: 10),

              if (_tipsLoaded) ...[
                GestureDetector(
                  onTap: _showNextTip,
                  child: Text(
                    "💡Tip: ${_currentTip}",
                    textAlign: TextAlign.center,
                    style: appTheme.bodyStyle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),

      // Bottom Navigation
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(8.0),
        child: GNav(
          gap: 8,
          selectedIndex: 0,
          onTabChange: (index) {
            if (index == 1) {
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
            } else if (index == 3) {
              Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  pageBuilder: (_, __, ___) => const SettingsPage(),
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

  // Reusable feature button widget
  Widget _buildFeatureButton({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.all(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 50),
          const SizedBox(height: 10),
          Text(label, style: const TextStyle(fontSize: 18)),
        ],
      ),
    );
  }
}
