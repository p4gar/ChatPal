import 'dart:convert';
import 'package:chatpal/home_page.dart';
import 'package:chatpal/quiz_history_page.dart';
import 'package:chatpal/settings_page.dart';
import 'package:chatpal/speech_page.dart';
import 'package:chatpal/user_data.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'profile_icon_button.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:provider/provider.dart';
import 'app_theme.dart';

class LearningPage extends StatefulWidget {
  final dynamic replayQuiz; // Accepts either Map or List
  const LearningPage({this.replayQuiz, super.key});

  @override
  State<LearningPage> createState() => _LearningPageState();
}

class _LearningPageState extends State<LearningPage> {
  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _isLoading = false;
  String _recognizedText = '';
  List<dynamic>? _quizData; // <-- Change to List

  String? _selectedAnswer;
  bool _isAnswered = false;
  int _currentQuizIndex = 0;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    if (widget.replayQuiz != null) {
      // If replayQuiz is a Map, wrap it in a List
      if (widget.replayQuiz is Map<String, dynamic>) {
        _quizData = [widget.replayQuiz];
      } else if (widget.replayQuiz is List) {
        _quizData = widget.replayQuiz as List;
      }
      _selectedAnswer = null;
      _isAnswered = false;
      _recognizedText = '';
    }
  }

  Future<void> _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            setState(() => _isListening = false);
          }
        },
      );

      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          onResult: (val) {
            setState(() => _recognizedText = val.recognizedWords);
          },
        );
      }
    } else {
      await _speech.stop();
      setState(() => _isListening = false);
    }
  }

  Future<void> _generateQuiz() async {
    setState(() {
      _isLoading = true;
      _quizData = null;
      _selectedAnswer = null;
      _isAnswered = false;
    });

    final geminiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$geminiKey',
    );

    final body = jsonEncode({
      "contents": [
        {
          "role": "user",
          "parts": [
            {
              "text":
                  "Generate 5 simple multiple-choice quiz questions in JSON format about: $_recognizedText. "
                  "For each question, provide 4 options labeled A, B, C, D — and make sure the correct answer appears in a random position (not always the first one). "
                  "Return exactly this JSON structure as an array: "
                  "[{\"question\":\"...\",\"options\":[\"A\",\"B\",\"C\",\"D\"],\"correct_answer\":\"...\"}]. "
                  "Do not include any explanations or markdown formatting.",
            },
          ],
        },
      ],
    });

    try {
      final resp = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        String text = data['candidates'][0]['content']['parts'][0]['text'];
        // clean JSON text
        text = text.replaceAll("```json", "").replaceAll("```", "").trim();
        final quizList = jsonDecode(text);
        setState(() {
          _quizData = quizList;
          _currentQuizIndex = 0;
          _selectedAnswer = null;
          _isAnswered = false;
        });

        final phone = UserData().phoneNumber ?? '';
        if (phone.isNotEmpty) {
          final topic = _recognizedText.trim().toLowerCase();
          final topicTitle = _recognizedText.trim(); // Keep original casing for display

          // First, create/update the topic document with metadata
          final topicRef = FirebaseFirestore.instance
              .collection('users')
              .doc(phone)
              .collection('topics')
              .doc(topic);

          await topicRef.set({
            'title': topicTitle, // Original text with proper casing
            'updatedAt': FieldValue.serverTimestamp(),
            'createdAt': FieldValue.serverTimestamp(), // Only set on create
            'questionCount': quizList.length, // Number of questions in this batch
          }, SetOptions(merge: true)); // Use merge to preserve createdAt on existing topics

          // Then add the questions to the subcollection
          for (var quiz in quizList) {
            await topicRef.collection('questions').add({
              'question': quiz['question'],
              'options': quiz['options'],
              'correct_answer': quiz['correct_answer'],
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
        }
      }
    } catch (e) {
      print("Error generating quiz: $e"); // <-- Console log
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error generating quiz: $e")));
    }

    setState(() => _isLoading = false);
  }

  void _checkAnswer(String selected) {
    if (_isAnswered) return;

    final quizList = _quizData as List<dynamic>;
    final q = quizList[_currentQuizIndex];

    // Normalize and compare by option letter (A/B/C/D) when possible
    final selectedOption = selected.trim();

    // Helper to extract letter from option like 'A. Text' or 'A) Text' or 'A Text'
    String extractLetter(String opt) {
      final s = opt.trim();
      if (s.isEmpty) return '';
      final first = s[0].toUpperCase();
      if (first.compareTo('A') >= 0 && first.compareTo('D') <= 0) {
        // check next char
        if (s.length > 1) {
          final next = s[1];
          if (next == '.' || next == ')' || next == ' ') return first;
        }
      }
      return '';
    }

    String deriveCorrectLetter(dynamic qdoc) {
      final raw = (qdoc['correct_answer'] ?? '').toString().trim();
      if (raw.isEmpty) return '';
      // If correct_answer is a single letter like 'A'
      if (raw.length == 1) return raw.toUpperCase();

      // If it's like 'A. ...' or starts with letter
      final first = raw[0].toUpperCase();
      if (first.compareTo('A') >= 0 && first.compareTo('D') <= 0) return first;

      // Otherwise, try to match the full option text
      final opts = List<String>.from(qdoc['options'] ?? []);
      for (var i = 0; i < opts.length; i++) {
        final opt = opts[i].trim();
        if (opt == raw || opt.contains(raw) || raw.contains(opt)) {
          return String.fromCharCode('A'.codeUnitAt(0) + i);
        }
      }

      return '';
    }

    final correctLetter = deriveCorrectLetter(q);
    final selectedLetter = extractLetter(selectedOption).isNotEmpty
        ? extractLetter(selectedOption)
        : // if option has no letter, try to match by text to find its index
        (() {
          final opts = List<String>.from(q['options'] ?? []);
          for (var i = 0; i < opts.length; i++) {
            final opt = opts[i].trim();
            if (opt == selectedOption || opt.contains(selectedOption) || selectedOption.contains(opt)) {
              return String.fromCharCode('A'.codeUnitAt(0) + i);
            }
          }
          return '';
        })();

    setState(() {
      _selectedAnswer = selectedOption;
      _isAnswered = true;
    });

    final isCorrect = (correctLetter.isNotEmpty && selectedLetter.isNotEmpty)
        ? (selectedLetter == correctLetter)
        : // fallback to text contains match
        selectedOption.contains((q['correct_answer'] ?? '').toString().trim());

    if (!isCorrect) {
      print("User selected wrong answer. Correct: ${q['correct_answer']}");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Learning Assistant"),
        actions: [
          ProfileIconButton(),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Quiz History',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QuizHistoryPage()),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _isLoading
              ? const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 20),
                    Text("Generating quiz..."),
                  ],
                )
              : _quizData != null
              ? _buildQuizUI()
              : _recognizedText.isEmpty
              ? _buildMicUI()
              : _buildConfirmUI(),
        ),
      ),

      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(8.0),
        child: GNav(
          gap: 8,
          selectedIndex: 2, // new tab index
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

  Widget _buildMicUI() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: _listen,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  _isListening
                      ? Colors.blue.withOpacity(0.7)
                      : Colors.lightBlueAccent.withOpacity(0.3),
                  Colors.white,
                ],
                center: Alignment.center,
                radius: 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: _isListening
                      ? Colors.blue.withOpacity(0.6)
                      : Colors.blue.withOpacity(0.2),
                  blurRadius: 30,
                  spreadRadius: 10,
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
        const SizedBox(height: 20),
        const Text("Tap the mic and say what you want to learn."),
      ],
    );
  }

  Widget _buildConfirmUI() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "\"$_recognizedText\"",
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontStyle: FontStyle.italic),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () => setState(() => _recognizedText = ''),
              child: const Text("Retry"),
            ),
            const SizedBox(width: 16),
            ElevatedButton(onPressed: _generateQuiz, child: const Text("OK")),
          ],
        ),
      ],
    );
  }

  Widget _buildQuizUI() {
    final quizList = _quizData as List<dynamic>;
    final q = quizList[_currentQuizIndex];
  // final correct = q['correct_answer']; (not used directly)
    // helpers for letter extraction (same logic as in _checkAnswer)
    String extractLetter(String opt) {
      final s = opt.trim();
      if (s.isEmpty) return '';
      final first = s[0].toUpperCase();
      if (first.compareTo('A') >= 0 && first.compareTo('D') <= 0) {
        if (s.length > 1) {
          final next = s[1];
          if (next == '.' || next == ')' || next == ' ') return first;
        }
      }
      return '';
    }

    String deriveCorrectLetter(dynamic qdoc) {
      final raw = (qdoc['correct_answer'] ?? '').toString().trim();
      if (raw.isEmpty) return '';
      if (raw.length == 1) return raw.toUpperCase();
      final first = raw[0].toUpperCase();
      if (first.compareTo('A') >= 0 && first.compareTo('D') <= 0) return first;
      final opts = List<String>.from(qdoc['options'] ?? []);
      for (var i = 0; i < opts.length; i++) {
        final opt = opts[i].trim();
        if (opt == raw || opt.contains(raw) || raw.contains(opt)) {
          return String.fromCharCode('A'.codeUnitAt(0) + i);
        }
      }
      return '';
    }

    final correctLetter = deriveCorrectLetter(q);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Question ${_currentQuizIndex + 1} of ${quizList.length}",
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Text(
          q['question'],
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        ...List.generate(4, (i) {
          final option = q['options'][i];
          Color? btnColor;

          if (_isAnswered) {
            // determine the letter for this option
            final optLetter = extractLetter(option).isNotEmpty
                ? extractLetter(option)
                : String.fromCharCode('A'.codeUnitAt(0) + i);

            if (correctLetter.isNotEmpty) {
              if (optLetter == correctLetter) {
                btnColor = Colors.green[300];
              } else if (option == _selectedAnswer || extractLetter(_selectedAnswer ?? '') == optLetter) {
                btnColor = Colors.red[300];
              } else {
                btnColor = Colors.grey[200];
              }
            } else {
              // fallback to text matching
              if (option.contains((q['correct_answer'] ?? '').toString())) {
                btnColor = Colors.green[300];
              } else if (option == _selectedAnswer) {
                btnColor = Colors.red[300];
              } else {
                btnColor = Colors.grey[200];
              }
            }
          }

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ElevatedButton(
              onPressed: () => _checkAnswer(option),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(250, 48),
                backgroundColor: btnColor,
              ),
              child: Text(option),
            ),
          );
        }),
        const SizedBox(height: 20),
        if (_isAnswered)
          Column(
            children: [
              Text(
                _isAnswered && (_selectedAnswer != null)
                    ? (() {
                        // determine selected letter
                        final sel = _selectedAnswer!.trim();
                        String selLetter = '';
                        if (sel.isNotEmpty) {
                          final first = sel[0].toUpperCase();
                          if (first.compareTo('A') >= 0 && first.compareTo('D') <= 0) selLetter = first;
                        }
                        if (selLetter.isEmpty) {
                          final opts = List<String>.from(q['options'] ?? []);
                          for (var idx = 0; idx < opts.length; idx++) {
                            final opt = opts[idx].trim();
                            if (opt == sel || opt.contains(sel) || sel.contains(opt)) {
                              selLetter = String.fromCharCode('A'.codeUnitAt(0) + idx);
                              break;
                            }
                          }
                        }

                        final corrLetter = correctLetter;
                        if (corrLetter.isNotEmpty && selLetter.isNotEmpty) {
                          return selLetter == corrLetter
                              ? "✅ Correct!"
                              : "❌ Wrong. The correct answer is: $corrLetter";
                        }

                        // fallback to text compare
                        final isCorrectText = _selectedAnswer!.contains((q['correct_answer'] ?? '').toString());
                        return isCorrectText
                            ? "✅ Correct!"
                            : "❌ Wrong. The correct answer is: ${q['correct_answer']}";
                      })()
                    : "",
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  if (_currentQuizIndex < quizList.length - 1) {
                    setState(() {
                      _currentQuizIndex++;
                      _selectedAnswer = null;
                      _isAnswered = false;
                    });
                  } else {
                    setState(() {
                      _recognizedText = '';
                      _quizData = null;
                      _selectedAnswer = null;
                      _isAnswered = false;
                      _currentQuizIndex = 0;
                    });
                  }
                },
                child: Text(
                  _currentQuizIndex < quizList.length - 1
                      ? "Next Question"
                      : "Finish",
                ),
              ),
            ],
          ),
      ],
    );
  }
}
