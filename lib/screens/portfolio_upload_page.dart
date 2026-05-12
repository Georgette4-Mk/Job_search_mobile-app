import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

class PortfolioUploadPage extends StatefulWidget {
  const PortfolioUploadPage({super.key});

  @override
  State<PortfolioUploadPage> createState() => _PortfolioUploadPageState();
}

class _PortfolioUploadPageState extends State<PortfolioUploadPage> {
  File? image;
  File? proof;
  final TextEditingController titleController = TextEditingController();

  Future pickImage(bool isProof) async {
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all fields")),
      );
      return;
    }

    try {
      // Upload final work image to Firebase Storage
      final imageRef = FirebaseStorage.instance
          .ref()
          .child("portfolio/${DateTime.now()}_final");
      await imageRef.putFile(image!);
      String imageUrl = await imageRef.getDownloadURL();

      // Upload work in progress image to Firebase Storage
      final proofRef = FirebaseStorage.instance
          .ref()
          .child("portfolio/${DateTime.now()}_proof");
      await proofRef.putFile(proof!);
      String proofUrl = await proofRef.getDownloadURL();

      // Send to backend
      var response = await http.post(
        Uri.parse("http://10.0.2.2:8000/api/portfolio/upload/"),
        body: {
          "title": titleController.text,
          "image_url": imageUrl,
          "proof_url": proofUrl,
          "artisan": "1",
        },
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Portfolio uploaded successfully")),
        );
        setState(() {
          image = null;
          proof = null;
          titleController.clear();
        });
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error uploading portfolio")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Upload Portfolio")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: "Portfolio Title",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => pickImage(false),
                child: const Text("Pick Final Work Image"),
              ),
              if (image != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Image.file(image!, height: 200, width: double.infinity, fit: BoxFit.cover),
                ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => pickImage(true),
                child: const Text("Pick Work in Progress Image"),
              ),
              if (proof != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Image.file(proof!, height: 200, width: double.infinity, fit: BoxFit.cover),
                ),
              const SizedBox(height: 30),
              Center(
                child: ElevatedButton(
                  onPressed: uploadPortfolio,
                  child: const Text("Upload Portfolio"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
