import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../services/portfolio_service.dart';
import '../services/notification_service.dart';
import '../services/auth_service.dart';

class PortfolioUploadPage extends StatefulWidget {
  const PortfolioUploadPage({super.key});

  @override
  State<PortfolioUploadPage> createState() => _PortfolioUploadPageState();
}

class _PortfolioUploadPageState extends State<PortfolioUploadPage> {
  File? image;
  File? proof;
  final TextEditingController titleController = TextEditingController();
  final PortfolioService _portfolioService = PortfolioService();
  final NotificationService _notificationService = NotificationService();
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  Future<void> pickImage(bool isProof) async {
    final ImagePicker picker = ImagePicker();
    final XFile? picked = await picker.pickImage(source: ImageSource.gallery);

    if (picked != null) {
      setState(() {
        if (isProof) {
          proof = File(picked.path);
        } else {
          image = File(picked.path);
        }
      });
    }
  }

  Future<void> uploadPortfolio() async {
    if (image == null || proof == null || titleController.text.isEmpty) {
      _showErrorDialog("Please fill all fields and select images");
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Upload final work image to Firebase Storage
      final imageRef = FirebaseStorage.instance
          .ref()
          .child("portfolio/${DateTime.now().millisecondsSinceEpoch}_final.jpg");
      await imageRef.putFile(image!);
      String imageUrl = await imageRef.getDownloadURL();

      // Upload work in progress image to Firebase Storage
      final proofRef = FirebaseStorage.instance
          .ref()
          .child("portfolio/${DateTime.now().millisecondsSinceEpoch}_proof.jpg");
      await proofRef.putFile(proof!);
      String proofUrl = await proofRef.getDownloadURL();

      // Send to backend
      final result = await _portfolioService.uploadPortfolio(
        title: titleController.text.trim(),
        imageUrl: imageUrl,
        proofUrl: proofUrl,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        await _notificationService.addNotification(
          userId: _authService.userId ?? _authService.currentUser?.uid ?? '',
          title: 'Portfolio updated',
          body: 'Your portfolio "${titleController.text.trim()}" has been uploaded successfully.',
          type: 'portfolio',
        );
        _showSuccessDialog(result['message']);
        setState(() {
          image = null;
          proof = null;
          titleController.clear();
        });
      } else {
        _showErrorDialog(result['message'] ?? "Failed to upload portfolio");
      }
    } catch (e) {
      if (mounted) {
        _showErrorDialog("Error: $e");
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSuccessDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Success"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Error"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E3A8A),
      appBar: AppBar(
        title: const Text("Upload Portfolio"),
        backgroundColor: const Color(0xFF1E3A8A),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Portfolio Title",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleController,
                decoration: InputDecoration(
                  hintText: "Enter portfolio title",
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // Final Work Image
              const Text(
                "Final Work Image",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                height: 200,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: image == null
                    ? GestureDetector(
                        onTap: () => pickImage(false),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.image_not_supported,
                              color: Colors.white,
                              size: 48,
                            ),
                            SizedBox(height: 10),
                            Text(
                              "Tap to select final work image",
                              style: TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      )
                    : Stack(
                        children: [
                          Image.file(
                            image!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: () => setState(() => image = null),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 30),

              // Work in Progress Image
              const Text(
                "Work in Progress Image",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                height: 200,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: proof == null
                    ? GestureDetector(
                        onTap: () => pickImage(true),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.image_not_supported,
                              color: Colors.white,
                              size: 48,
                            ),
                            SizedBox(height: 10),
                            Text(
                              "Tap to select progress image",
                              style: TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      )
                    : Stack(
                        children: [
                          Image.file(
                            proof!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: () => setState(() => proof = null),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 40),

              // Upload Button
              Center(
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : ElevatedButton(
                        onPressed: uploadPortfolio,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 50,
                            vertical: 15,
                          ),
                        ),
                        child: const Text(
                          "UPLOAD PORTFOLIO",
                          style: TextStyle(
                            color: Color(0xFF1E3A8A),
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
