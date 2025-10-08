import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;

class SpeechPage extends StatefulWidget {
  const SpeechPage({super.key});

  @override
  State<SpeechPage> createState() => _SpeechPageState();
}

class _SpeechPageState extends State<SpeechPage> {
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _lastWords = '';
  String _assistantReply = '';
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    // ignore: avoid_print
    print('SpeechPage initState');
  }

  Future<void> _listen() async {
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
      // When the user stops listening, send the transcription to the assistant.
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

    // ignore: avoid_print
    print('Sending to Gemini: $userText');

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

      // Use GEMINI_API_URL if provided, otherwise default to the Google Generative endpoint.
      final geminiUrl =
          dotenv.env['GEMINI_API_URL'] ??
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';
      // Google generative API accepts API keys as query param `key` for simple usage.
      final uri = Uri.parse(
        geminiUrl,
      ).replace(queryParameters: {'key': geminiKey});

      final body = jsonEncode({
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': userText},
            ],
          },
        ],
        'generationConfig': {'maxOutputTokens': 1024, 'temperature': 0.7},
      });

      // Add a timeout so the UI isn't stuck indefinitely.
      // ignore: avoid_print
      print('POST $uri');
      http.Response resp;
      try {
        resp = await http
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: body,
            )
            .timeout(const Duration(seconds: 15));
      } on TimeoutException catch (te) {
        // ignore: avoid_print
        print('Request timed out: $te');
        setState(() {
          _assistantReply =
              'Request timed out (15s). Please check network connectivity.';
          _isSending = false;
        });
        return;
      } on SocketException catch (se) {
        // ignore: avoid_print
        print('Socket error: $se');
        setState(() {
          _assistantReply = 'Network error: $se';
          _isSending = false;
        });
        return;
      }

      // Debug log the response status and body
      // ignore: avoid_print
      print('Gemini response status: ${resp.statusCode}');
      // ignore: avoid_print
      print('Gemini response body: ${resp.body}');

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        String reply = '';

        if (data is Map) {
          // Shape 1: candidates: [{ content: { parts: [{ text: '...' }] } }]
          if (data['candidates'] is List && data['candidates'].isNotEmpty) {
            final cand = data['candidates'][0];
            if (cand is Map) {
              final content = cand['content'];

              // Case: content is Map -> parts: [{text: ...}]
              if (content is Map &&
                  content['parts'] is List &&
                  content['parts'].isNotEmpty) {
                final part = content['parts'][0];
                if (part is Map && part['text'] is String) {
                  reply = part['text'];
                }
              }
              // Case: content is List -> [{text: ...}]
              else if (content is List && content.isNotEmpty) {
                final first = content[0];
                if (first is Map && first['text'] is String) {
                  reply = first['text'];
                }
              }
              // Fallback: text directly inside candidate
              else if (cand['text'] is String) {
                reply = cand['text'];
              }
            }
          }

          // Shape 2: output -> [{content: [{text: '...'}]}]
          if (reply.isEmpty &&
              data['output'] is List &&
              data['output'].isNotEmpty) {
            final out0 = data['output'][0];
            if (out0 is Map &&
                out0['content'] is List &&
                out0['content'].isNotEmpty) {
              final c0 = out0['content'][0];
              if (c0 is Map && c0['text'] is String) {
                reply = c0['text'];
              }
            }
          }
        }

        setState(() {
          _assistantReply = reply.trim().isNotEmpty
              ? reply.trim()
              : '(No response from assistant)';
        });
      } else {
        try {
          final errorData = jsonDecode(resp.body);
          final errorMessage = errorData['message'] ?? resp.body;

          setState(() {
            _assistantReply = 'Error ${resp.statusCode}: $errorMessage';
          });
        } catch (e) {
          // If the body isn’t valid JSON
          setState(() {
            _assistantReply = 'Error ${resp.statusCode}: ${resp.body}';
          });
        }
      }
    } catch (e) {
      setState(() {
        _assistantReply = 'Request failed: $e';
      });
    } finally {
      setState(() {
        _isSending = false;
      });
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
                scale: _isListening ? 1.2 : 1.0, // Pulsing size change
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
                        center: Alignment.center,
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

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0, // 1 = mic (center item)
        selectedItemColor: Colors.deepPurple,
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        onTap: (index) {
          // Handle navigation here
          if (index == 0) {
            // Go to Home
          } else if (index == 1) {
            // Already on Voice
          } else if (index == 2) {
            // Go to Settings
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_phone),
            label: 'Report',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_circle),
            label: 'Account',
          ),
        ],
      ),
    );
  }
}
