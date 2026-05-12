import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class FindJobPage extends StatefulWidget {
  const FindJobPage({super.key});

  @override
  State<FindJobPage> createState() => _FindJobPageState();
}

class _FindJobPageState extends State<FindJobPage> {
  List appliedJobs = [];
  List jobs = [];

  @override
  void initState() {
    super.initState();
    fetchAppliedJobs();
    fetchMatchedJobs();
  }

  Future<void> fetchAppliedJobs() async {
    final res = await http.get(
      Uri.parse("http://10.0.2.2:8000/api/my-applications/?artisan=1"),
    );

    if (res.statusCode == 200) {
      setState(() {
        appliedJobs = jsonDecode(res.body);
      });
    }
  }

  Future<void> fetchMatchedJobs() async {
    final response = await http.get(
      Uri.parse("http://10.0.2.2:8000/api/match-jobs/?artisan=1"),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      setState(() {
        jobs = data;
      });
    }
  }

  Future<void> applyJob(int jobId) async {
    await http.post(
      Uri.parse("http://10.0.2.2:8000/api/apply/"),
      body: {
        "job": jobId.toString(),
        "artisan": "1",
      },
    );
    await fetchAppliedJobs();
  }

  Future fetchJobDetails(int id) async {
    final res = await http.get(
      Uri.parse("http://10.0.2.2:8000/api/jobs/$id/"),
    );

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Find Jobs")),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: jobs.length,
        itemBuilder: (context, index) {
          final job = jobs[index];
          final isApplied = appliedJobs.contains(job['id'] as int);

          return GestureDetector(
            onTap: () => _showJobDetails(job),
            child: Card(
              margin: const EdgeInsets.symmetric(vertical: 10),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                job['title'] as String,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(job['location'] as String),
                            ],
                          ),
                        ),
                        if (isApplied)
                          Container(
                            padding: const EdgeInsets.all(6),
                            color: Colors.green,
                            child: const Text(
                              "Applied",
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (job['is_expiring_soon'] == true)
                          Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.all(6),
                            color: Colors.orange,
                            child: const Text(
                              "Expires Soon",
                              style: TextStyle(color: Colors.white, fontSize: 12),
                            ),
                          ),
                        if (job['match_score'] != null)
                          Text(
                            "Match Score: ${job['match_score']}",
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.blue,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (!isApplied)
                      ElevatedButton(
                        onPressed: () => applyJob(job['id'] as int),
                        child: const Text("Apply"),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showJobDetails(Map job) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(job['title'] as String),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Location: ${job['location'] as String}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text('Deadline: ${job['deadline']}'),
              const SizedBox(height: 10),
              Text(job['description'] as String? ?? 'No description'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}