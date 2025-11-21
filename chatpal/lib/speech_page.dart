import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:chatpal/home_page.dart';
import 'package:chatpal/learning_page.dart';
import 'package:chatpal/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'profile_icon_button.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_data.dart';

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
  bool _isSpeaking = false;
  String _lastWords = '';
  final List<_ChatMessage> _messages = [];
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _textController = TextEditingController();
  bool _isLoadingMessages = true;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _flutterTts = FlutterTts();

    _flutterTts.setLanguage("en-US");
    _flutterTts.setSpeechRate(0.5);
    _flutterTts.setVolume(1.0);
    _flutterTts.setPitch(1.0);

    // 🔊 Track TTS speaking state
    _flutterTts.setStartHandler(() {
      setState(() => _isSpeaking = true);
    });
    _flutterTts.setCompletionHandler(() {
      setState(() => _isSpeaking = false);
    });
    _flutterTts.setCancelHandler(() {
      setState(() => _isSpeaking = false);
    });

    // Load previous conversation messages from Firestore
    _loadConversationHistory();
  }

  Future<void> _loadConversationHistory() async {
    try {
      final phoneNumber = UserData().phoneNumber;
      if (phoneNumber == null || phoneNumber.isEmpty) {
        setState(() => _isLoadingMessages = false);
        return;
      }

      // Get messages from Firestore, ordered by timestamp
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(phoneNumber)
          .collection('conversations')
          .doc('main') // You can have multiple conversations by using different doc IDs
          .collection('messages')
          .orderBy('timestamp', descending: false)
          .get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _messages.clear();
          for (final doc in snapshot.docs) {
            _messages.add(
              _ChatMessage(
                text: doc['text'] ?? '',
                isUser: doc['isUser'] ?? true,
                timestamp: (doc['timestamp'] as Timestamp).toDate(),
              ),
            );
          }
          _isLoadingMessages = false;
        });
        // Auto-scroll to latest message
        Future.delayed(const Duration(milliseconds: 300), () {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      } else {
        setState(() => _isLoadingMessages = false);
      }
    } catch (e) {
      debugPrint('Error loading conversation history: $e');
      setState(() => _isLoadingMessages = false);
    }
  }

  Future<void> _saveMessageToFirestore(_ChatMessage message) async {
    try {
      final phoneNumber = UserData().phoneNumber;
      if (phoneNumber == null || phoneNumber.isEmpty) return;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(phoneNumber)
          .collection('conversations')
          .doc('main')
          .collection('messages')
          .add({
        'text': message.text,
        'isUser': message.isUser,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error saving message to Firestore: $e');
    }
  }

  Future<void> _clearConversation() async {
    try {
      final phoneNumber = UserData().phoneNumber;
      if (phoneNumber == null || phoneNumber.isEmpty) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(phoneNumber)
          .collection('conversations')
          .doc('main')
          .collection('messages')
          .get();

      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }

      setState(() => _messages.clear());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Conversation cleared')),
      );
    } catch (e) {
      debugPrint('Error clearing conversation: $e');
    }
  }

  Future<void> _listen() async {
    if (!_isListening) {
      try {
        // hide keyboard if visible
        FocusScope.of(context).unfocus();

        final bool available = await _speech.initialize(
          onStatus: (status) {
            // Automatically stop listening when user stops speaking
            if (status == 'done' || status == 'notListening') {
              setState(() => _isListening = false);
            }
            debugPrint('Speech status: $status');
          },
          onError: (error) {
            debugPrint('Speech error: $error');
            setState(() => _isListening = false);
          },
        );

        debugPrint('Speech initialize available=$available');

        if (!available) {
          // Provide user feedback
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Microphone unavailable or permission denied')),
          );
          return;
        }

        setState(() => _isListening = true);

        try {
          await _speech.listen(
            onResult: (val) {
              setState(() {
                _lastWords = val.recognizedWords;
                _textController.text = _lastWords;
                _textController.selection = TextSelection.fromPosition(
                  TextPosition(offset: _textController.text.length),
                );
              });
            },
            listenFor: const Duration(seconds: 60),
            pauseFor: const Duration(seconds: 3),
            cancelOnError: true,
            partialResults: true,
          );
        } catch (e) {
          debugPrint('Error while starting listen(): $e');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to start listening: $e')),
          );
          setState(() => _isListening = false);
        }
      } catch (e) {
        debugPrint('Speech initialize exception: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Microphone error: $e')),
        );
        setState(() => _isListening = false);
      }
    } else {
      // Stop listening manually if mic pressed again
      try {
        await _speech.stop();
      } catch (e) {
        debugPrint('Error stopping speech: $e');
      }
      setState(() => _isListening = false);
    }
  }

  void _addMessage(_ChatMessage message) {
    setState(() => _messages.add(message));
    // Save message to Firestore
    _saveMessageToFirestore(message);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendToAssistant(String userText) async {
    setState(() => _isSending = true);

    try {
      final geminiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
      if (geminiKey.isEmpty) {
        _addMessage(
          _ChatMessage(
            text: 'Error: GEMINI_API_KEY not found in .env file.',
            isUser: false,
          ),
        );
        setState(() => _isSending = false);
        return;
      }

      final geminiUrl =
          dotenv.env['GEMINI_API_URL'] ??
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

      final uri = Uri.parse(
        geminiUrl,
      ).replace(queryParameters: {'key': geminiKey});

      // Build conversation history as context for the AI
      final List<Map<String, dynamic>> contents = [];
      
      // Add all previous messages (excluding the current one) to give context
      for (final msg in _messages) {
        contents.add({
          'role': msg.isUser ? 'user' : 'model',
          'parts': [
            {'text': msg.text},
          ],
        });
      }
      
      // Add the current user message
      contents.add({
        'role': 'user',
        'parts': [
          {'text': userText},
        ],
      });

      final body = jsonEncode({
        'systemInstruction': {
          'parts': [
            {
              'text': '''
You are "ChatPal" — a digital assistant designed to help elderly users learn, understand, and safely use modern technology.

Your goals and boundaries:
1. You must only provide information or assistance related to technology (e.g. smartphones, computers, internet, messaging apps, online safety, scam awareness, etc.).
2. If the user asks about unrelated or personal topics, kindly redirect them back to learning or understanding technology.
3. Always use a warm, friendly, and patient tone — like a caring teacher helping a grandparent.
4. Use clear, step-by-step instructions in short sentences (about 10 lines or fewer).
5. Avoid technical jargon. Use simple, relatable comparisons (e.g., "like taking a photo with your phone").
6. Never give health, legal, financial, or emergency advice.
7. Focus on building confidence and independence in technology use.
8. Keep answers age-friendly and easy to read.
9. Remember and reference previous messages in the conversation to provide contextual help.
        ''',
            },
          ],
        },
        'contents': contents,
        'generationConfig': {'maxOutputTokens': 2048, 'temperature': 0.8},
      });

      final resp = await http
          .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 20));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        String reply = '';

        if (data['candidates'] != null &&
            data['candidates'].isNotEmpty &&
            data['candidates'][0]['content']?['parts'] != null) {
          reply = data['candidates'][0]['content']['parts'][0]['text'] ?? '';
        }

        reply = reply.trim().isNotEmpty
            ? reply.trim()
            : '(No response from assistant)';
        _addMessage(_ChatMessage(text: reply, isUser: false));

        // 🔊 Speak the response
        await _flutterTts.speak(reply);
      } else {
        _addMessage(
          _ChatMessage(
            text: 'Error ${resp.statusCode}: ${resp.body}',
            isUser: false,
          ),
        );
      }
    } on TimeoutException {
      _addMessage(
        _ChatMessage(
          text: 'Request timed out. Please try again.',
          isUser: false,
        ),
      );
    } on SocketException {
      _addMessage(
        _ChatMessage(
          text: 'Network error. Please check your connection.',
          isUser: false,
        ),
      );
    } catch (e) {
      _addMessage(
        _ChatMessage(text: 'Something went wrong: $e', isUser: false),
      );
    } finally {
      setState(() => _isSending = false);
    }
  }

  Future<void> _stopSpeaking() async {
    await _flutterTts.stop();
    setState(() => _isSpeaking = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ChatPal'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Clear conversation',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Clear Conversation?'),
                  content: const Text('This will delete all messages in this conversation.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      onPressed: () {
                        Navigator.pop(context);
                        _clearConversation();
                      },
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
            },
          ),
          ProfileIconButton(),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Chat display area
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final msg = _messages[index];

                    // Bubble widget
                    final bubble = Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                      decoration: BoxDecoration(
                        color: msg.isUser ? Colors.green[300] : Colors.white,
                        boxShadow: msg.isUser
                            ? []
                            : [BoxShadow(color: Colors.black12, blurRadius: 4, spreadRadius: 1)],
                        borderRadius: msg.isUser
                            ? const BorderRadius.only(
                                topLeft: Radius.circular(16),
                                topRight: Radius.circular(16),
                                bottomLeft: Radius.circular(16),
                                bottomRight: Radius.circular(4),
                              )
                            : const BorderRadius.only(
                                topLeft: Radius.circular(16),
                                topRight: Radius.circular(16),
                                bottomLeft: Radius.circular(4),
                                bottomRight: Radius.circular(16),
                              ),
                      ),
                      child: Text(
                        msg.text,
                        style: TextStyle(fontSize: 16, color: msg.isUser ? Colors.white : Colors.black87),
                      ),
                    );

                    if (msg.isUser) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Flexible(child: bubble),
                          const SizedBox(width: 8),
                          // small user avatar (optional)
                          const CircleAvatar(radius: 14, child: Icon(Icons.person, size: 16)),
                        ],
                      );
                    } else {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const CircleAvatar(radius: 16, child: Icon(Icons.smart_toy, size: 18)),
                          const SizedBox(width: 8),
                          Flexible(child: bubble),
                        ],
                      );
                    }
                  },
              ),
            ),

            // Input bar (voice + text + send)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              color: Colors.grey[100],
              child: Row(
                children: [
                  // Mic button
                  IconButton(
                    icon: Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      color: _isListening ? Colors.red : Colors.black54,
                    ),
                    onPressed: _listen,
                  ),
                  if (_isSpeaking)
                    IconButton(
                      icon: const Icon(Icons.stop, color: Colors.redAccent),
                      onPressed: _stopSpeaking,
                    ),

                  // Editable text box
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      onChanged: (val) => _lastWords = val,
                      decoration: const InputDecoration(
                        hintText: 'Speak or type your question...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),

                  // Send button
                  IconButton(
                    icon: const Icon(Icons.send, color: Colors.blueAccent),
                    onPressed: () {
                      final text = _lastWords.trim();
                      if (text.isNotEmpty) {
                        // Add user's message immediately
                        _addMessage(_ChatMessage(text: text, isUser: true));

                        // Clear input field
                        _textController.clear();
                        setState(() => _lastWords = '');

                        // Send to assistant (will add assistant reply when available)
                        _sendToAssistant(text);
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(8.0),
        child: GNav(
          gap: 8,
          selectedIndex: 1, // new tab index
          onTabChange: (index) {
            if (index == 0) {
              Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  pageBuilder: (_, __, ___) => const HomePage(),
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
}

class _ChatMessage {
  final String text;
  final bool isUser;
  final DateTime? timestamp;
  
  _ChatMessage({
    required this.text,
    required this.isUser,
    this.timestamp,
  });
}
