import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_data.dart';
import 'learning_page.dart';

class QuizHistoryPage extends StatelessWidget {
  const QuizHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final phone = UserData().phoneNumber ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Quiz History')),
      body: phone.isEmpty
          ? const Center(child: Text('No user logged in.'))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(phone)
                  .collection('topics')
                  .snapshots(),
              builder: (context, topicSnapshot) {
                if (topicSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!topicSnapshot.hasData || topicSnapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No topics found.'));
                }

                final topics = topicSnapshot.data!.docs;

                return ListView.builder(
                  itemCount: topics.length,
                  itemBuilder: (context, index) {
                    final topicDoc = topics[index];
                    final topicName = topicDoc.id;

                    return StreamBuilder<QuerySnapshot>(
                      stream: topicDoc.reference.collection('questions').snapshots(),
                      builder: (context, questionSnapshot) {
                        if (!questionSnapshot.hasData) {
                          return const SizedBox.shrink();
                        }

                        final questionCount = questionSnapshot.data!.docs.length;

                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 3,
                          child: ListTile(
                            title: Text(
                              topicName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            subtitle: Text('$questionCount questions'),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                            onTap: () async {
                              final questionDocs =
                                  questionSnapshot.data!.docs.map((d) => d.data()).toList();

                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => LearningPage(
                                    replayQuiz: questionDocs,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
    );
  }
}
