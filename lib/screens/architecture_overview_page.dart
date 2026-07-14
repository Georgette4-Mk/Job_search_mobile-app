import 'package:flutter/material.dart';

class ArchitectureOverviewPage extends StatelessWidget {
  const ArchitectureOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('3-Tier Architecture'),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Unified 3-tier flow',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A8A),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'The app is structured so the Flutter client, Django logic layer, and storage services work together as one connected system.',
                style: TextStyle(fontSize: 15, color: Colors.black87),
              ),
              const SizedBox(height: 20),
              _tierCard(
                icon: Icons.phone_iphone,
                title: 'Presentation Tier (Client)',
                subtitle: 'Flutter Mobile App',
                accent: const Color(0xFF2563EB),
                items: [
                  'Login / Signup',
                  'Landing dashboard',
                  'Job search and job details',
                  'Post job',
                  'Portfolio upload',
                  'User profile actions',
                ],
              ),
              const SizedBox(height: 12),
              const Center(child: Icon(Icons.arrow_downward, size: 28, color: Color(0xFF2563EB))),
              const SizedBox(height: 12),
              _tierCard(
                icon: Icons.memory,
                title: 'Application Tier (Logic)',
                subtitle: 'Python Django Backend',
                accent: const Color(0xFF0F766E),
                items: [
                  'JWT authentication',
                  'Business rules for jobs and applications',
                  'AI matching for relevant jobs',
                  'Portfolio management endpoints',
                  'Notification handling for user updates',
                ],
              ),
              const SizedBox(height: 12),
              const Center(child: Icon(Icons.arrow_downward, size: 28, color: Color(0xFF2563EB))),
              const SizedBox(height: 12),
              _tierCard(
                icon: Icons.storage,
                title: 'Data Tier (Storage)',
                subtitle: 'MySQL, Firebase Storage, and FCM',
                accent: const Color(0xFF7C3AED),
                items: [
                  'MySQL for users, jobs, applications, and reviews',
                  'Firebase Storage for portfolio images and proof files',
                  'Firebase Cloud Messaging for push notifications',
                ],
              ),
              const SizedBox(height: 24),
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'How the layers connect',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      _flowRow('1. User action', 'The Flutter UI collects input and sends it through service classes.'),
                      const SizedBox(height: 8),
                      _flowRow('2. Backend logic', 'Django validates requests, applies business rules, and returns results.'),
                      const SizedBox(height: 8),
                      _flowRow('3. Persistent storage', 'MySQL and Firebase store the user and media data used by the app.'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tierCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accent,
    required List<String> items,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: accent.withValues(alpha: 0.16),
                  child: Icon(icon, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...items.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle, color: accent, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(item)),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _flowRow(String heading, String description) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            heading,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 5,
          child: Text(description),
        ),
      ],
    );
  }
}
