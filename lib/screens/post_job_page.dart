import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

String? token;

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

  Future<void> postJob() async {
    final response = await http.post(
      Uri.parse("http://10.0.2.2:8000/api/jobs/create/"),
      headers: {
        "Authorization": "Bearer $token",
      },
      body: {
        "title": titleController.text,
        "description": descController.text,
        "location": locationController.text,
        "employer": "1", // replace with logged-in user ID
      },
    );

    if (response.statusCode == 200) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Job Posted Successfully")),
      );
      titleController.clear();
      descController.clear();
      locationController.clear();
      companyController.clear();
      phoneController.clear();
      emailController.clear();
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error posting job")),
      );
    }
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

          // ✅ Prevent overflow
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // 🔹 TOP ROW (PROFILE + BACK)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [

                    // 👤 Profile Icon
                    const CircleAvatar(
                      radius: 25,
                      backgroundImage: AssetImage('assets/profile.jpg'), // optional
                    ),

                    // 🔙 BACK BUTTON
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

                // 🔹 TITLE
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

                _label("JOB TITLE:"),
                _inputField(titleController),

                _label("JOB DESCRIPTION:"),
                _inputField(descController),

                _label("LOCATION:"),
                _inputField(locationController),

                const SizedBox(height: 30),

                // 🔹 EDIT & DELETE
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _actionButton("EDIT"),
                    _actionButton("DELETE"),
                  ],
                ),

                const SizedBox(height: 25),

                // 🔹 POST BUTTON
                Center(
                  child: ElevatedButton(
                    onPressed: postJob,
                    child: const Text("POST"),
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

  // 🔹 LABEL TEXT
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

  // 🔹 INPUT FIELD
  Widget _inputField(TextEditingController controller) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: TextField(
        controller: controller,
        decoration: const InputDecoration(
          border: InputBorder.none,
        ),
      ),
    );
  }

  // 🔹 BUTTONS (EDIT / DELETE / POST)
  Widget _actionButton(String text, {double width = 140}) {
    return Container(
      width: width,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            color: Color(0xFF2563EB),
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}