import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class ScamCheckPage extends StatelessWidget {
  const ScamCheckPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Scam Check"), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              const Text(
                "Choose what you’d like to check:",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              _buildOptionCard(
                context,
                icon: Icons.link,
                color: Colors.blueAccent,
                title: "Check a URL Link",
                subtitle: "Scan a website link for scams or phishing.",
                destination: const ScamLinkPage(),
              ),
              const SizedBox(height: 16),

              _buildOptionCard(
                context,
                icon: Icons.insert_drive_file,
                color: Colors.orangeAccent,
                title: "Scan a File",
                subtitle: "Check if a file or attachment is malicious.",
                destination: const ScamFilePage(),
              ),
              const SizedBox(height: 16),

              _buildOptionCard(
                context,
                icon: Icons.email,
                color: Colors.redAccent,
                title: "Analyze Email or Message",
                subtitle: "Detect scam or spam in messages or emails.",
                destination: const ScamMessagePage(),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required Widget destination,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => destination));
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: color.withOpacity(0.2),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 14, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -------------------------------
// The three subpages below
// -------------------------------

class ScamLinkPage extends StatefulWidget {
  const ScamLinkPage({super.key});

  @override
  State<ScamLinkPage> createState() => _ScamLinkPageState();
}

class _ScamLinkPageState extends State<ScamLinkPage> {
  final TextEditingController _urlController = TextEditingController();
  bool _isLoading = false;
  Map<String, dynamic>? _scanResult;
  bool _showAdvanced = false;
  String? _error;

  void _onUrlChanged() => setState(() {});

  @override
  void initState() {
    super.initState();
    _urlController.addListener(_onUrlChanged);
  }

  @override
  void dispose() {
    _urlController.removeListener(_onUrlChanged);
    _urlController.dispose();
    super.dispose();
  }

  Future<void> checkUrlSafety() async {
    final apiKey = dotenv.env['IPQS_API_KEY'] ?? '';
    final userUrl = _urlController.text.trim();

    if (apiKey.isEmpty) {
      setState(() => _error = "Missing IPQS API key (check .env).");
      return;
    }
    if (userUrl.isEmpty) {
      setState(() => _error = "Please enter a URL to check.");
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _scanResult = null;
      _showAdvanced = false;
    });

    final encodedUrl = Uri.encodeComponent(userUrl);
    final apiUrl =
        'https://www.ipqualityscore.com/api/json/url/$apiKey/$encodedUrl';

    try {
      // log the outgoing request for debugging
      print('IPQS request: $apiUrl');

      final response = await http.get(Uri.parse(apiUrl));

      // log response for debugging
      print('IPQS response: ${response.statusCode} ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _scanResult = data;
        });
      } else {
        // include response body so you can see API error message
        setState(() {
          _error = "Error: ${response.statusCode} - ${response.body}";
        });
      }
    } catch (e, st) {
      print('Network/parse error: $e\n$st');
      setState(() {
        _error = "Network error: $e";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Widget _buildResultSummary(Map<String, dynamic> data) {
    bool unsafe = data['unsafe'] ?? false;
    bool phishing = data['phishing'] ?? false;
    bool malware = data['malware'] ?? false;
    String domain = data['domain'] ?? 'Unknown';
    String category = data['category'] ?? 'Unknown';
    String trust = data['domain_trust'] ?? 'Unknown';
    int riskScore = data['risk_score'] ?? 0;

    bool isSafe = !(unsafe || phishing || malware);

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      color: isSafe ? Colors.green.shade50 : Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Text(
              isSafe
                  ? "✅ This link appears to be safe."
                  : "⚠️ This link is unsafe!",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isSafe ? Colors.green : Colors.redAccent,
              ),
            ),
            const SizedBox(height: 10),
            Text("Domain: $domain", style: const TextStyle(fontSize: 16)),
            Text("Category: $category", style: const TextStyle(fontSize: 16)),
            Text("Trust Level: $trust", style: const TextStyle(fontSize: 16)),
            Text(
              "Risk Score: $riskScore",
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 15),
            ElevatedButton.icon(
              icon: Icon(
                _showAdvanced ? Icons.arrow_drop_up : Icons.arrow_drop_down,
              ),
              label: Text(
                _showAdvanced
                    ? "Hide Advanced Details"
                    : "View Advanced Details",
              ),
              onPressed: () => setState(() => _showAdvanced = !_showAdvanced),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdvancedDetails(Map<String, dynamic> data) {
    final entries = data.entries.map((e) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Text(
                "${e.key}:",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Expanded(flex: 5, child: Text(e.value.toString())),
          ],
        ),
      );
    }).toList();

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 3,
      margin: const EdgeInsets.only(top: 10),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(child: Column(children: entries)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("URL Scam Check")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _urlController,
              decoration: InputDecoration(
                labelText: "Enter URL",
                hintText: "https://example.com",
                prefixIcon: const Icon(Icons.link),
                suffixIcon: _urlController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _urlController.clear();
                          setState(() {
                            _scanResult = null;
                            _error = null;
                            _showAdvanced = false;
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : checkUrlSafety,
              icon: const Icon(Icons.search),
              label: const Text("Check Link"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 14,
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (_isLoading) const CircularProgressIndicator(),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            if (_scanResult != null) ...[
              _buildResultSummary(_scanResult!),
              if (_showAdvanced)
                Expanded(child: _buildAdvancedDetails(_scanResult!)),
            ],
          ],
        ),
      ),
    );
  }
}

class ScamFilePage extends StatelessWidget {
  const ScamFilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Scan a File")),
      body: const Center(
        child: Text(
          "Upload a file to check if it's malicious.",
          style: TextStyle(fontSize: 18),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class ScamMessagePage extends StatefulWidget {
  const ScamMessagePage({super.key});

  @override
  State<ScamMessagePage> createState() => _ScamMessagePageState();
}

class _ScamMessagePageState extends State<ScamMessagePage> {
  final TextEditingController _controller = TextEditingController();
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _result;

  void _onChanged() => setState(() {});

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Please paste a message or email to analyze.');
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
      _result = null;
    });

    try {
      await _sendToAssistant(text);
    } catch (e) {
      setState(() => _error = 'Analysis failed: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Sends the user's text to Gemini-style generative API and attempts to parse
  /// a JSON object with { probability, verdict, reasons, confidence }.
  Future<void> _sendToAssistant(String userText) async {
    setState(() => _isLoading = true);

    try {
      final geminiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
      if (geminiKey.isEmpty) {
        setState(
          () => _error = 'Error: GEMINI_API_KEY not found in .env file.',
        );
        return;
      }

      final geminiUrl =
          dotenv.env['GEMINI_API_URL'] ??
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

      final uri = Uri.parse(
        geminiUrl,
      ).replace(queryParameters: {'key': geminiKey});

      final systemText =
          '''You are "ChatPal" — a digital assistant designed to help elderly users learn, understand, and safely use modern technology.

When given an email or message, analyze whether it is a scam or not. Respond ONLY with a single JSON object (no extra text) with these fields:

- "probability": integer 0-100 representing likelihood this is a scam
- "verdict": one of ["scam", "suspicious", "not_scam"]
- "reasons": an array of short strings with concrete reasons (3-6 items)
- "confidence": number 0.0-1.0

Analyze the following message and return only the JSON object. Keep responses short and concrete.''';

      final body = jsonEncode({
        'systemInstruction': {
          'parts': [
            {'text': systemText},
          ],
        },
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': userText},
            ],
          },
        ],
        'generationConfig': {'maxOutputTokens': 1024, 'temperature': 0.0},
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
        } else if (data['output'] is String) {
          reply = data['output'];
        } else {
          reply = resp.body;
        }

        reply = reply.trim().isNotEmpty
            ? reply.trim()
            : '(No response from assistant)';

        // Try to parse reply as JSON
        try {
          final parsed = json.decode(reply);
          if (parsed is Map<String, dynamic>) {
            setState(() => _result = parsed);
            return;
          }
        } catch (_) {
          // Attempt to extract a JSON block
          final jsonStart = reply.indexOf('{');
          final jsonEnd = reply.lastIndexOf('}');
          if (jsonStart != -1 && jsonEnd != -1 && jsonEnd > jsonStart) {
            final block = reply.substring(jsonStart, jsonEnd + 1);
            try {
              final parsed = json.decode(block);
              if (parsed is Map<String, dynamic>) {
                setState(() => _result = parsed);
                return;
              }
            } catch (_) {
              // fallthrough to raw
            }
          }
        }

        // If we couldn't parse JSON, show raw reply
        setState(() => _result = {'raw': reply});
      } else {
        setState(() => _error = 'Error ${resp.statusCode}: ${resp.body}');
      }
    } on TimeoutException {
      setState(() => _error = 'Request timed out. Please try again.');
    } on SocketException {
      setState(() => _error = 'Network error. Please check your connection.');
    } catch (e) {
      setState(() => _error = 'Something went wrong: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildResultCard(Map<String, dynamic> data) {
    final probability = (data['probability'] is num)
        ? (data['probability'] as num).toInt()
        : null;
    final confidence = (data['confidence'] is num)
        ? (data['confidence'] as num).toDouble()
        : null;
    final verdict =
        data['verdict']?.toString()?.toLowerCase() ??
        (probability != null && probability > 70 ? 'scam' : 'suspicious');

    final reasons = <String>[];
    if (data['reasons'] is List) {
      for (final r in data['reasons']) {
        reasons.add(r.toString());
      }
    }

    final raw = data['raw']?.toString() ?? '';
    final percent =
        probability ?? (confidence != null ? (confidence * 100).round() : null);

    // Verdict colors
    Color verdictColor;
    switch (verdict) {
      case 'scam':
        verdictColor = Colors.redAccent;
        break;
      case 'suspicious':
        verdictColor = Colors.orangeAccent;
        break;
      case 'not_scam':
        verdictColor = Colors.green;
        break;
      default:
        verdictColor = Colors.grey;
    }

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 4,
      shadowColor: Colors.black26,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Verdict row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: verdictColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    verdict.toUpperCase(),
                    style: TextStyle(
                      color: verdictColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (percent != null)
                  Text(
                    '$percent%',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: verdictColor,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // Progress bar
            if (percent != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: LinearProgressIndicator(
                  value: (percent.clamp(0, 100)) / 100.0,
                  minHeight: 10,
                  backgroundColor: Colors.grey.shade300,
                  valueColor: AlwaysStoppedAnimation(verdictColor),
                ),
              ),
            if (percent != null) const SizedBox(height: 16),

            // Reasons
            if (reasons.isNotEmpty) ...[
              Text(
                'Why this message might be risky:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              for (final r in reasons)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '• ',
                        style: TextStyle(fontSize: 18, color: Colors.grey[700]),
                      ),
                      Expanded(child: Text(r, style: TextStyle(fontSize: 15))),
                    ],
                  ),
                ),
            ] else
              Text(
                'No specific reasons detected, but review carefully.',
                style: TextStyle(fontSize: 15, color: Colors.grey[700]),
              ),

            const SizedBox(height: 12),

            // Advanced raw output toggle
            if (raw.isNotEmpty)
              ExpansionTile(
                title: Text(
                  'Show advanced details',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      raw,
                      style: const TextStyle(
                        fontSize: 14,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  bool _showAdvanced = false; // boolean for show advanced details button

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analyze Email or Message')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              minLines: 6,
              maxLines: 12,
              decoration: InputDecoration(
                alignLabelWithHint: true,
                labelText: 'Paste email or message here',
                hintText:
                    'Copy a suspicious email or SMS message and paste it here',
                prefixIcon: const Padding(
                  padding: EdgeInsets.all(12.0),
                  child: Icon(Icons.message),
                ),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _controller.clear();
                          setState(() {
                            _result = null;
                            _error = null;
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _analyze,
                    icon: const Icon(Icons.search),
                    label: const Text('Analyze'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    _controller.text =
                        'Urgent: Your account has been compromised. Click https://phishy.example.com to verify and avoid suspension.';
                  },
                  icon: const Icon(Icons.auto_fix_high),
                  label: const Text('Example'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade200,
                    foregroundColor: Colors.black,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_isLoading) const LinearProgressIndicator(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
            const SizedBox(height: 12),

            // --- Results ---
            if (_result != null)
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildResultCard(_result!),
                      const SizedBox(height: 12),
                      // Toggle button for raw debug
                      if (_result != null)
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _showAdvanced = !_showAdvanced;
                            });
                          },
                          icon: Icon(
                            _showAdvanced
                                ? Icons.expand_less
                                : Icons.expand_more,
                          ),
                          label: Text(
                            _showAdvanced
                                ? 'Hide advanced details'
                                : 'Show advanced details',
                          ),
                        ),

                      // Show raw only if toggled
                      if (_showAdvanced)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Raw result (debug)',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  const JsonEncoder.withIndent(
                                    '  ',
                                  ).convert(_result),
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
