import 'package:flutter/material.dart';
import '../services/job_service.dart';
import '../services/notification_service.dart';
import '../services/auth_service.dart';

class PostJobPage extends StatefulWidget {
  const PostJobPage({super.key});

  @override
  State<PostJobPage> createState() => _PostJobPageState();
}

class _PostJobPageState extends State<PostJobPage> {
  final TextEditingController titleController = TextEditingController();
  final TextEditingController descController = TextEditingController();
  final TextEditingController locationController = TextEditingController();
  final TextEditingController companyController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  
  final JobService _jobService = JobService();
  final NotificationService _notificationService = NotificationService();
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  Future<void> postJob() async {
    // Validate inputs
    if (titleController.text.isEmpty || 
        descController.text.isEmpty || 
        locationController.text.isEmpty) {
      _showErrorDialog("Please fill in all required fields");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await _jobService.postJob(
        title: titleController.text.trim(),
        description: descController.text.trim(),
        location: locationController.text.trim(),
        company: companyController.text.trim(),
        phone: phoneController.text.trim(),
        email: emailController.text.trim(),
      );

      if (!mounted) return;

      if (result['success'] == true) {
        await _notificationService.addNotification(
          userId: _authService.userId ?? _authService.currentUser?.uid ?? '',
          title: 'Job posted',
          body: 'Your job "${titleController.text.trim()}" is now live for applicants.',
          type: 'job',
        );
        _showSuccessDialog(result['message']);
        // Clear form
        titleController.clear();
        descController.clear();
        locationController.clear();
        companyController.clear();
        phoneController.clear();
        emailController.clear();
      } else {
        _showErrorDialog(result['message'] ?? "Failed to post job");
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
              Navigator.pop(context); // Go back to landing page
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
    descController.dispose();
    locationController.dispose();
    companyController.dispose();
    phoneController.dispose();
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E3A8A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🔹 TOP ROW (PROFILE + BACK)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const CircleAvatar(
                      radius: 25,
                      backgroundImage: AssetImage('assets/profile.jpg'),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                      },
                      child: Container(
                        width: 140,
                        height: 45,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: const Center(
                          child: Text(
                            "BACK",
                            style: TextStyle(
                              color: Color(0xFF2563EB),
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                const Center(
                  child: Text(
                    "JOB POSTING",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // 🔹 FORM FIELDS
                _label("EMPLOYER/COMPANY NAME:"),
                _inputField(companyController),

                _label("PHONE NO:"),
                _inputField(phoneController),

                _label("EMAIL:"),
                _inputField(emailController),

                _label("JOB TITLE: *"),
                _inputField(titleController),

                _label("JOB DESCRIPTION: *"),
                _inputField(descController, maxLines: 4),

                _label("LOCATION: *"),
                _inputField(locationController),

                const SizedBox(height: 30),

                // 🔹 POST BUTTON WITH LOADING STATE
                Center(
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : ElevatedButton(
                          onPressed: postJob,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 50,
                              vertical: 15,
                            ),
                          ),
                          child: const Text(
                            "POST JOB",
                            style: TextStyle(
                              color: Color(0xFF2563EB),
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
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 15, bottom: 5),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _inputField(
    TextEditingController controller, {
    int maxLines = 1,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: const InputDecoration(
          border: InputBorder.none,
        ),
      ),
    );
  }
}
