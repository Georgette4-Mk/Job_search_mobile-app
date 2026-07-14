import 'package:http/http.dart' as http;
import 'dart:convert';
import 'auth_service.dart';
import 'api_config.dart';

class PortfolioService {
  static final PortfolioService _instance = PortfolioService._internal();
  
  PortfolioService._internal();
  
  factory PortfolioService() {
    return _instance;
  }

  String get baseUrl => ApiConfig.baseUrl;
  final AuthService _authService = AuthService();

  /// Upload portfolio with image and proof
  Future<Map<String, dynamic>> uploadPortfolio({
    required String title,
    required String imageUrl,
    required String proofUrl,
  }) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/portfolio/upload/"),
        headers: {
          "Authorization": "Bearer ${_authService.token}",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "title": title,
          "image_url": imageUrl,
          "proof_url": proofUrl,
          "artisan": _authService.userId,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          "success": true,
          "message": "Portfolio uploaded successfully",
          "data": jsonDecode(response.body),
        };
      } else {
        return {
          "success": false,
          "message": response.body.isNotEmpty 
              ? jsonDecode(response.body)['message'] ?? "Failed to upload portfolio"
              : "Error: ${response.statusCode}",
        };
      }
    } catch (e) {
      return {
        "success": false,
        "message": "Error: $e",
      };
    }
  }

  /// Fetch user's portfolio
  Future<List<Map<String, dynamic>>> fetchPortfolio() async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/portfolio/?artisan=${_authService.userId}"),
        headers: {
          "Authorization": "Bearer ${_authService.token}",
        },
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      print("Error fetching portfolio: $e");
      return [];
    }
  }
}
