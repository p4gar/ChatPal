import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:chatpal/home_page.dart';
import 'package:chatpal/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;

class SpeechPage extends StatefulWidget {
  const SpeechPage({super.key});

  @override
  State<SpeechPage> createState() => _SpeechPageState();
}

class _SpeechPageState extends State<SpeechPage> {
  late stt.SpeechToText _speech;
  late FlutterTts _flutterTts;
  bool _isListening = false;
  bool _isSending = false;
  String _lastWords = '';
  String _assistantReply = '';

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _flutterTts = FlutterTts();

    // Configure TTS
    _flutterTts.setLanguage("en-US");
    _flutterTts.setSpeechRate(0.5);
    _flutterTts.setVolume(1.0);
    _flutterTts.setPitch(1.0);
  }

  Future<void> _listen() async {
    // Stop TTS if it’s speaking (avoid overlap)

    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (val) => setState(() {}),
        onError: (val) => setState(() {}),
      );

      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          onResult: (val) => setState(() {
            _lastWords = val.recognizedWords;
          }),
        );
      }
    } else {
      setState(() => _isListening = false);
      await _speech.stop();

      if (_lastWords.trim().isNotEmpty) {
        await _sendToAssistant(_lastWords.trim());
      }
    }
  }

  Future<void> _sendToAssistant(String userText) async {
    setState(() {
      _isSending = true;
      _assistantReply = '';
    });

    try {
      final geminiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
      if (geminiKey.isEmpty) {
        setState(() {
          _assistantReply =
              'GEMINI_API_KEY is not set in .env. Please add it to use Gemini API.';
          _isSending = false;
        });
        return;
      }

      final geminiUrl =
          dotenv.env['GEMINI_API_URL'] ??
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

      final uri = Uri.parse(
        geminiUrl,
      ).replace(queryParameters: {'key': geminiKey});

      final body = jsonEncode({
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': 'Give a simple, step-by-step answer. Be concise and direct.\n\n$userText'},
            ],
          },
        ],
        'generationConfig': {'maxOutputTokens': 2048, 'temperature': 0.5},
      });

      // Send request
      final resp = await http
          .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 20));

      print('Gemini response status: ${resp.statusCode}');
      print('Gemini response body: ${resp.body}');

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        String reply = '';

        if (data['candidates'] != null &&
            data['candidates'].isNotEmpty &&
            data['candidates'][0]['content']?['parts'] != null) {
          reply = data['candidates'][0]['content']['parts'][0]['text'] ?? '';
        }

        setState(() {
          _assistantReply = reply.trim().isNotEmpty
              ? reply.trim()
              : '(No response from assistant)';
          _isSending = false;
        });

        // ✅ Use TTS after UI updates — safe and awaited
        if (_assistantReply.isNotEmpty) {
          await _flutterTts.speak(_assistantReply);
        }
      } else {
        final errorMessage = _tryGetErrorMessage(resp.body);
        setState(() {
          _assistantReply = 'Error ${resp.statusCode}: $errorMessage';
          _isSending = false;
        });
      }
    } on TimeoutException {
      setState(() {
        _assistantReply = 'Request timed out. Please try again.';
        _isSending = false;
      });
    } on SocketException {
      setState(() {
        _assistantReply = 'Network error. Please check your connection.';
        _isSending = false;
      });
    } catch (e) {
      setState(() {
        _assistantReply = 'Request failed: $e';
        _isSending = false;
      });
    }
  }

  String _tryGetErrorMessage(String body) {
    try {
      final json = jsonDecode(body);
      return json['message'] ?? body;
    } catch (_) {
      return body;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ChatPal')),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 8.0,
                ),
                child: Text(
                  _lastWords.isEmpty
                      ? 'Tap the mic and start speaking'
                      : _lastWords,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20),
                ),
              ),
              if (_isSending)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: CircularProgressIndicator(),
                ),
              if (_assistantReply.isNotEmpty && !_isSending)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 8.0,
                  ),
                  child: Text(
                    _assistantReply,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              AnimatedScale(
                scale: _isListening ? 1.2 : 1.0,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
                child: GestureDetector(
                  onTap: _listen,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          _isListening
                              ? Colors.blueAccent.withOpacity(0.7)
                              : Colors.lightBlueAccent.withOpacity(0.3),
                          Colors.white,
                        ],
                        radius: 0.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _isListening
                              ? Colors.blueAccent.withOpacity(0.6)
                              : Colors.blueAccent.withOpacity(0.2),
                          blurRadius: _isListening ? 30 : 10,
                          spreadRadius: _isListening ? 12 : 5,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        _isListening ? Icons.mic : Icons.mic_none,
                        size: 40,
                        color: Colors.blueAccent,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),

      // Optional taskbar at bottom
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Container(
          child: GNav(
            gap: 8,
            selectedIndex: 1, // Set this to 0 for Home page
            onTabChange: (index) {
              if (index == 0) {
                // Already here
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
                // Already here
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
