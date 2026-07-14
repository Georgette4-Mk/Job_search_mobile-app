import 'package:flutter/material.dart';
import '../services/job_service.dart';
import 'job_details_page.dart';
import 'portfolio_upload_page.dart';

class FindJobPage extends StatefulWidget {
  final String? titleFilter;
  final String? locationFilter;

  const FindJobPage({super.key, this.titleFilter, this.locationFilter});

  @override
  State<FindJobPage> createState() => _FindJobPageState();
}

class _FindJobPageState extends State<FindJobPage> {
  final JobService _jobService = JobService();
  List<Map<String, dynamic>> jobs = [];
  List<int> appliedJobs = [];
  bool _isLoading = true;
  bool _isApplying = false;

  String _getJobStatus(Map<String, dynamic> job, bool isApplied) {
    final expiresSoon = job['is_expiring_soon'] == true;
    final deadline = job['deadline']?.toString() ?? '';
    final statusValue = (job['status'] ?? job['application_status'] ?? '').toString().toLowerCase();

    if (isApplied) {
      return 'Applied';
    }

    if (statusValue.contains('expired') || statusValue.contains('closed')) {
      return 'Expired';
    }

    if (statusValue.contains('pending')) {
      return 'Pending';
    }

    if (statusValue.contains('accepted')) {
      return 'Accepted';
    }

    if (statusValue.contains('rejected')) {
      return 'Rejected';
    }

    if (expiresSoon || deadline.isNotEmpty) {
      return 'Open';
    }

    return 'Available';
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'applied':
        return Colors.green;
      case 'expired':
      case 'rejected':
        return Colors.red;
      case 'pending':
      case 'accepted':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  @override
  void initState() {
    super.initState();
    _loadJobs();
  }

  int _parseJobId(dynamic id) {
    if (id is int) return id;
    if (id is String) return int.tryParse(id) ?? 0;
    return 0;
  }

  Future<void> _loadJobs() async {
    setState(() => _isLoading = true);

    final title = widget.titleFilter;
    final location = widget.locationFilter;
    List<Map<String, dynamic>> jobList = [];

    if ((title != null && title.isNotEmpty) ||
        (location != null && location.isNotEmpty)) {
      jobList = await _jobService.searchJobs(
        title: title,
        location: location,
      );
    } else {
      jobList = await _jobService.fetchMatchedJobs();
      if (jobList.isEmpty) {
        jobList = await _jobService.fetchAvailableJobs();
      }
    }

    final appliedList = await _jobService.fetchAppliedJobs();

    if (mounted) {
      setState(() {
        jobs = jobList;
        appliedJobs = appliedList;
        _isLoading = false;
      });
    }
  }

  Future<void> _applyJob(int jobId) async {
    setState(() => _isApplying = true);
    try {
      final result = await _jobService.applyJob(jobId);

      if (!mounted) return;

      if (result['success'] == true) {
        // Refresh applied jobs list
        await _loadJobs();
        _showSnackBar(result['message'] ?? "Application submitted", color: Colors.green);
      } else {
        _showSnackBar(result['message'] ?? "Failed to apply", color: Colors.red);
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar("Error: $e", color: Colors.red);
    } finally {
      if (mounted) {
        setState(() => _isApplying = false);
      }
    }
  }

  void _showSnackBar(String message, {Color color = Colors.red}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
      ),
    );
  }

  void _viewJobDetails(int jobId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => JobDetailsPage(jobId: jobId),
      ),
    ).then((_) {
      // Refresh the list when coming back from job details
      _loadJobs();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Find Jobs"),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file),
            tooltip: 'Upload Portfolio',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PortfolioUploadPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : jobs.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.work_off, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        "No jobs available",
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadJobs,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: jobs.length,
                    itemBuilder: (context, index) {
                      final job = jobs[index];
                      final jobId = _parseJobId(job['id']);
                      final isApplied = jobId > 0 && appliedJobs.contains(jobId);
                      final status = _getJobStatus(job, isApplied);

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Job Title and Applied Badge
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          job['title'] as String? ?? 'No Title',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            const Icon(Icons.location_on,
                                                size: 16, color: Colors.grey),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                job['location'] as String? ??
                                                    'No Location',
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.grey,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _getStatusColor(status),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      status,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Match score and expiring soon badges
                              Wrap(
                                spacing: 8,
                                children: [
                                  if (job['is_expiring_soon'] == true)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.orange,
                                        borderRadius:
                                            BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        "Expires Soon",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  if (job['match_score'] != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.blue,
                                        borderRadius:
                                            BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        "Match: ${job['match_score']}%",
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade700,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'Status: $status',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Action buttons
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _viewJobDetails(jobId),
                                      child: const Text("View Details"),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (!isApplied)
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: _isApplying
                                            ? null
                                            : () => _applyJob(jobId),
                                        child: _isApplying
                                            ? const SizedBox(
                                                height: 20,
                                                width: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : const Text("Apply"),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
