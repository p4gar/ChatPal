import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'home_page.dart';

class CompleteProfilePage extends StatefulWidget {
  final String phoneNumber;
  const CompleteProfilePage({required this.phoneNumber, super.key});

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  int _step = 0;
  String? _name, _email;
  int? _age;
  bool? _gender;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();

  void _nextStep() {
    if (_step == 0) _nameController.clear();
    if (_step == 1) _emailController.clear();
    if (_step == 2) _ageController.clear();
    setState(() {
      _step++;
    });
  }

  Future<void> _saveProfile() async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.phoneNumber)
        .set({
          'phone': widget.phoneNumber,
          'name': _name,
          'email': _email,
          'age': _age,
          'gender': _gender,
        });
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomePage()),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "What's your name? (Optional)",
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Name'),
              onChanged: (v) => _name = v,
            ),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: _nextStep, child: const Text('Next')),
          ],
        );
      case 1:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "What's your email? (Optional)",
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
              onChanged: (v) => _email = v,
            ),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: _nextStep, child: const Text('Next')),
          ],
        );
      case 2:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "How old are you? (Optional)",
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _ageController,
              decoration: const InputDecoration(labelText: 'Age'),
              keyboardType: TextInputType.number,
              onChanged: (v) {
                if (v.isNotEmpty) {
                  final parsed = int.tryParse(v);
                  if (parsed != null) _age = parsed;
                } else {
                  _age = null;
                }
              },
            ),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: _nextStep, child: const Text('Next')),
          ],
        );
      case 3:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "What's your gender? (Optional)",
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Gender'),
              items: [
                DropdownMenuItem(value: 'male', child: Text('Male')),
                DropdownMenuItem(value: 'female', child: Text('Female')),
              ],
              onChanged: (v) {
                if (v == 'male') {
                  _gender = true;
                } else if (v == 'female') {
                  _gender = false;
                }
              },
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saveProfile,
              child: const Text('Finish'),
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Complete Profile')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(child: _buildStep()),
      ),
    );
  }
}
