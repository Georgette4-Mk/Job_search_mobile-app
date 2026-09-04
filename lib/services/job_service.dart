import 'package:http/http.dart' as http;
import 'dart:convert';
import 'auth_service.dart';
import 'api_config.dart';

class JobService {
  static final JobService _instance = JobService._internal();

  JobService._internal();

  factory JobService() {
    return _instance;
  }

  String get baseUrl => ApiConfig.baseUrl;
  final AuthService _authService = AuthService();

  Future<Map<String, String>> _defaultHeaders({bool json = true}) async {
    if (_authService.token == null) {
      await _authService.refreshToken();
    }

    final headers = <String, String>{};
    if (json) {
      headers["Content-Type"] = "application/json";
    }
    if (_authService.token != null && _authService.token!.isNotEmpty) {
      headers["Authorization"] = "Bearer ${_authService.token}";
    }
    return headers;
  }

  String _extractMessage(String body, String fallback) {
    try {
      final data = jsonDecode(body);
      if (data is Map<String, dynamic>) {
        if (data['message'] != null) return data['message'].toString();
        if (data['detail'] != null) return data['detail'].toString();
      }
    } catch (_) {
      // ignore invalid JSON
    }
    return body.isNotEmpty ? body : fallback;
  }

  /// Post a new job
  Future<Map<String, dynamic>> postJob({
    required String title,
    required String description,
    required String location,
    String? company,
    String? phone,
    String? email,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse("$baseUrl/jobs/create/"),
            headers: await _defaultHeaders(),
            body: jsonEncode({
              "title": title,
              "description": description,
              "location": location,
              "company": company,
              "phone": phone,
              "email": email,
              "employer": _authService.userId,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          "success": true,
          "message": "Job posted successfully",
          "data": jsonDecode(response.body),
        };
      } else {
        final message = _extractMessage(response.body, "Failed to post job");
        return {
          "success": false,
          "message": "${response.statusCode}: $message",
        };
      }
    } catch (e) {
      return {
        "success": false,
        "message":
            "Unable to reach backend at $baseUrl/jobs/create/. Please confirm Django is running and the host is reachable. Error: $e",
      };
    }
  }

  /// Fetch jobs that match user's skills
  Future<List<Map<String, dynamic>>> fetchMatchedJobs() async {
    try {
      final uri = Uri.parse("$baseUrl/match-jobs/").replace(
        queryParameters: {
          if (_authService.userId != null) 'artisan': _authService.userId!,
        },
      );
      final response = await http
          .get(uri, headers: await _defaultHeaders())
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) {
          return data.cast<Map<String, dynamic>>();
        }
      }
      return [];
    } catch (e) {
      print("Error fetching jobs: $e");
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchAvailableJobs() async {
    try {
      final uri = Uri.parse("$baseUrl/jobs/");
      final response = await http
          .get(uri, headers: await _defaultHeaders())
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) {
          return data.cast<Map<String, dynamic>>();
        }
      }
      return [];
    } catch (e) {
      print("Error fetching available jobs: $e");
      return [];
    }
  }

  /// Fetch job details
  Future<Map<String, dynamic>?> fetchJobDetails(int jobId) async {
    try {
      final response = await http
          .get(
            Uri.parse("$baseUrl/jobs/$jobId/"),
            headers: await _defaultHeaders(),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print("Error fetching job details: $e");
      return null;
    }
  }

  /// Apply for a job
  Future<Map<String, dynamic>> applyJob(int jobId) async {
    try {
      final response = await http
          .post(
            Uri.parse("$baseUrl/apply/"),
            headers: await _defaultHeaders(),
            body: jsonEncode({"job": jobId, "artisan": _authService.userId}),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          "success": true,
          "message": "Application submitted successfully",
        };
      } else {
        final message = _extractMessage(
          response.body,
          "Failed to apply for job",
        );
        return {
          "success": false,
          "message": "${response.statusCode}: $message",
        };
      }
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  /// Fetch the user's applications, including their current status.
  Future<List<Map<String, dynamic>>> fetchApplications() async {
    try {
      final uri = Uri.parse("$baseUrl/my-applications/").replace(
        queryParameters: {
          if (_authService.userId != null) 'artisan': _authService.userId!,
        },
      );
      final response = await http
          .get(uri, headers: await _defaultHeaders())
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) {
          return data.whereType<Map<String, dynamic>>().toList();
        }
      }
      return [];
    } catch (e) {
      print("Error fetching applications: $e");
      return [];
    }
  }

  /// Fetch IDs for callers that only need to know which jobs were applied to.
  Future<List<int>> fetchAppliedJobs() async {
    final applications = await fetchApplications();
    return applications
        .map((application) => application['job_id'])
        .whereType<int>()
        .toList();
  }

  /// Search jobs by title and location
  Future<List<Map<String, dynamic>>> searchJobs({
    String? title,
    String? location,
  }) async {
    try {
      final queryParameters = <String, String>{
        if (title != null && title.isNotEmpty) 'title': title,
        if (location != null && location.isNotEmpty) 'location': location,
      };

      final uri = Uri.parse("$baseUrl/jobs/").replace(
        queryParameters: queryParameters.isNotEmpty ? queryParameters : null,
      );

      final response = await http
          .get(uri, headers: await _defaultHeaders())
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) {
          return data.cast<Map<String, dynamic>>();
        }
      }
      return [];
    } catch (e) {
      print("Error searching jobs: $e");
      return [];
    }
  }
}
