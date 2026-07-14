import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../services/api_config.dart';
import 'landing_page.dart';

class SignupScreen extends StatefulWidget {
  final String userType; // 'employee' or 'employer'

  const SignupScreen({super.key, required this.userType});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController dobController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController locationController = TextEditingController();

  final Color primaryBlue = const Color(0xFF3466E9);
  final Color lightBg = const Color(0xFFEDEEFE);

  bool isLoading = false;
  bool _passwordVisible = false;

  Future<void> _syncUserWithBackend(String uid, String email) async {
    try {
      await http.post(
        Uri.parse("${ApiConfig.baseUrl}/firebase-login/"),
        body: {
          "uid": uid,
          "email": email,
        },
      ).timeout(const Duration(seconds: 8));
    } catch (error) {
      debugPrint('Backend sync skipped during signup: $error');
    }
  }

  Future<void> signup() async {
    final fullName = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    final phone = phoneController.text.trim();
    final location = locationController.text.trim();

    if (fullName.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name, email, and password.')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;
      if (user != null) {
        String uid = user.uid;

        await _syncUserWithBackend(uid, email);

        try {
          await http.post(
            Uri.parse("${ApiConfig.baseUrl}/register-profile/"),
            body: {
              "uid": uid,
              "full_name": fullName,
              "phone": phone,
              "location": location,
              "user_type": widget.userType,
            },
          ).timeout(const Duration(seconds: 8));
        } catch (error) {
          debugPrint('Profile sync skipped during signup: $error');
        }

        await AuthService().initializeUser();

        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'fullName': fullName,
          'dob': dobController.text.trim(),
          'email': email,
          'phone': phone,
          'location': location,
          'userType': widget.userType,
          'createdAt': FieldValue.serverTimestamp(),
        });

        await user.updateDisplayName(fullName);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signup successful')),
      );

      // Navigate to the main landing page so the user can access the full flow
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LandingPage()),
      );
    } on FirebaseAuthException catch (e) {
      final message = e.code == 'email-already-in-use'
          ? 'This email is already in use.'
          : e.code == 'invalid-email'
              ? 'The email address is invalid.'
              : e.code == 'weak-password'
                  ? 'The password is too weak.'
                  : e.message ?? 'Signup failed. Please try again.';

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Signup failed: $e')),
      );
    }

    setState(() => isLoading = false);
  }

  Future<void> googleSignup() async {
    try {
      setState(() => isLoading = true);
      
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        setState(() => isLoading = false);
        return;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential user = await FirebaseAuth.instance.signInWithCredential(credential);
      String uid = user.user!.uid;
      String email = user.user!.email ?? googleUser.email;

      await _syncUserWithBackend(uid, email);
      await AuthService().initializeUser();

      if (!mounted) return;
      final localContext = context;
      Navigator.pop(localContext);
    } catch (e) {
      if (!mounted) return;
      final localContext = context;
      ScaffoldMessenger.of(localContext).showSnackBar(
        SnackBar(content: Text('Google signup error: $e')),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  Widget buildTextField(
    String label,
    TextEditingController controller, {
    bool obscure = false,
    TextInputType keyboardType = TextInputType.text,
    bool isPasswordField = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: TextField(
        controller: controller,
        obscureText: isPasswordField ? !_passwordVisible : obscure,
        keyboardType: keyboardType,
        style: TextStyle(color: primaryBlue, fontSize: 13),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: primaryBlue, fontSize: 13),
          enabledBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: primaryBlue),
          ),
          suffixIcon: isPasswordField
              ? IconButton(
                  icon: Icon(
                    _passwordVisible ? Icons.visibility : Icons.visibility_off,
                    color: primaryBlue,
                  ),
                  onPressed: () {
                    setState(() {
                      _passwordVisible = !_passwordVisible;
                    });
                  },
                )
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String userTypeDisplay = widget.userType == 'employee' ? 'Employee' : 'Employer';
    
    return Scaffold(
      backgroundColor: primaryBlue,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            const CircleAvatar(
              radius: 44,
              backgroundImage: AssetImage("assets/logo.png"),
            ),
            const SizedBox(height: 8),
            Column(
              children: [
                const Text(
                  "Sign up",
                  style: TextStyle(
                    fontSize: 24,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "as $userTypeDisplay",
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: lightBg,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(40),
                    topRight: Radius.circular(40),
                  ),
                ),
                child: ListView(
                  children: [
                    buildTextField('Full Name', nameController),
                    buildTextField('Date of Birth', dobController),
                    buildTextField(
                      'Email',
                      emailController,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    buildTextField(
                      'Password',
                      passwordController,
                      isPasswordField: true,
                    ),
                    buildTextField(
                      'Phone Number',
                      phoneController,
                      keyboardType: TextInputType.phone,
                    ),
                    buildTextField('Location', locationController),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: isLoading ? null : signup,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: primaryBlue,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text(
                              'SIGN UP',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: Divider(color: primaryBlue)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: Text(
                            "OR",
                            style: TextStyle(
                              color: primaryBlue,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: primaryBlue)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: isLoading ? null : googleSignup,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: primaryBlue, width: 1.5),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.g_mobiledata, size: 20, color: Color(0xFFEA4335)),
                            const SizedBox(width: 8),
                            Text(
                              "Continue with Google",
                              style: TextStyle(
                                color: primaryBlue,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: Text(
                        "Already have an account?",
                        style: TextStyle(color: primaryBlue, fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 6),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: primaryBlue,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text(
                        "LOGIN",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
