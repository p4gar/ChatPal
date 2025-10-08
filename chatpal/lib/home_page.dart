import 'package:chatpal/settings_page.dart';
import 'package:chatpal/speech_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_nav_bar/google_nav_bar.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final FlutterTts _tts = FlutterTts();
  bool _ttsReady = false;
  String _status = "Initializing TTS...";

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setEngine("com.google.android.tts"); // force Google TTS
      await _tts.setLanguage("en-US");
      await _tts.setSpeechRate(0.5);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);

      // Test if language is supported
      var isSupported = await _tts.isLanguageAvailable("en-US");
      if (isSupported == true) {
        setState(() {
          _ttsReady = true;
          _status = "TTS is ready! Tap to test speech.";
        });
      } else {
        setState(() {
          _status = "TTS language not supported or engine not installed.";
        });
      }
    } catch (e) {
      setState(() {
        _status = "TTS initialization failed: $e";
      });
    }
  }

  Future<void> _speak() async {
    if (!_ttsReady) return;
    await _tts.stop();
    var result = await _tts.speak("Hello there! Text to Speech is now working.");
    setState(() {
      _status = "Tried speaking. Result: $result";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("ChatPal")),
      body: Center(
        child: ElevatedButton(
          onPressed: _speak,
          child: const Text("Speak Now"),
        ),
      ),


      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Container(
          child: GNav(
            gap: 8,
            selectedIndex: 0, // Set this to 0 for Home page
            onTabChange: (index) {
              if (index == 0) {
                // Already here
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
                Navigator.pushReplacement(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (context, animation1, animation2) =>
                        const SettingsPage(),
                    transitionDuration: Duration.zero,
                    reverseTransitionDuration: Duration.zero,
                  ),
                );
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
