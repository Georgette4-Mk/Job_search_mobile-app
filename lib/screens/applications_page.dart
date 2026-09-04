import 'package:flutter/material.dart';
import '../services/job_service.dart';

class ApplicationsPage extends StatefulWidget {
  const ApplicationsPage({super.key});

  @override
  State<ApplicationsPage> createState() => _ApplicationsPageState();
}

class _ApplicationsPageState extends State<ApplicationsPage> {
  final JobService _jobService = JobService();
  final List<Map<String, dynamic>> _applications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadApplications();
  }

  Future<void> _loadApplications() async {
    setState(() => _isLoading = true);

    try {
      final applications = await _jobService.fetchApplications();
      final loadedApplications = <Map<String, dynamic>>[];

      for (final application in applications) {
        final jobId = application['job_id'];
        final jobDetails = jobId is int
            ? await _jobService.fetchJobDetails(jobId)
            : null;
        if (jobDetails != null) {
          loadedApplications.add({
            'id': application['id'],
            'title': jobDetails['title'] ?? 'Job',
            'location': jobDetails['location'] ?? 'Location not listed',
            'status': application['status'] ?? 'applied',
            'description': jobDetails['description'] ?? 'No description',
          });
        }
      }

      if (mounted) {
        setState(() {
          _applications
            ..clear()
            ..addAll(loadedApplications);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to load applications: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Applications'),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _applications.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'You have not applied to any jobs yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadApplications,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _applications.length,
                itemBuilder: (context, index) {
                  final application = _applications[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      title: Text(application['title'] ?? 'Job'),
                      subtitle: Text(
                        application['location'] ?? 'Location not listed',
                      ),
                      trailing: Chip(
                        label: Text(_statusLabel(application['status'])),
                        backgroundColor: _statusColor(
                          application['status'],
                        ).withAlpha(30),
                        labelStyle: TextStyle(
                          color: _statusColor(application['status']),
                        ),
                      ),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              application['description'] ??
                                  'Job details available soon.',
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
    );
  }

  String _statusLabel(dynamic status) {
    final value = (status ?? 'applied').toString().replaceAll('_', ' ');
    return value[0].toUpperCase() + value.substring(1);
  }

  Color _statusColor(dynamic status) {
    switch (status) {
      case 'accepted':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'under_review':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }
}
