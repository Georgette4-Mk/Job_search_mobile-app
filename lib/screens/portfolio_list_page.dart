import 'package:flutter/material.dart';
import '../services/portfolio_service.dart';
import 'portfolio_upload_page.dart';

class PortfolioListPage extends StatefulWidget {
  const PortfolioListPage({super.key});

  @override
  State<PortfolioListPage> createState() => _PortfolioListPageState();
}

class _PortfolioListPageState extends State<PortfolioListPage> {
  final PortfolioService _portfolioService = PortfolioService();
  final List<Map<String, dynamic>> _portfolios = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPortfolios();
  }

  Future<void> _loadPortfolios() async {
    setState(() => _isLoading = true);
    try {
      final result = await _portfolioService.fetchPortfolio();
      if (mounted) {
        setState(() {
          _portfolios
            ..clear()
            ..addAll(result);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to load portfolios: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Portfolios'),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PortfolioUploadPage()),
              ).then((_) => _loadPortfolios());
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _portfolios.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No portfolio items yet. Add your work samples to build your profile.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadPortfolios,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _portfolios.length,
                    itemBuilder: (context, index) {
                      final item = _portfolios[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          title: Text(item['title'] ?? 'Portfolio item'),
                          subtitle: Text(item['image_url'] ?? item['proof_url'] ?? 'Portfolio item'),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
