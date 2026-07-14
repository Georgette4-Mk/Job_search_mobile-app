import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../services/api_config.dart';
import 'landing_page.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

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
      debugPrint('Backend sync skipped during login: $error');
    }
  }

  Future<void> login() async {
    try {
      setState(() => isLoading = true);

      UserCredential user = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
              email: emailController.text,
              password: passwordController.text);

      String uid = user.user!.uid;

      await _syncUserWithBackend(uid, emailController.text.trim());
      await AuthService().initializeUser();

      if (!mounted) return;
      final localContext = context;
      Navigator.pushReplacement(
        localContext,
        MaterialPageRoute(builder: (_) => const LandingPage()),
      );
    } catch (e) {
      if (!mounted) return;
      final localContext = context;
      ScaffoldMessenger.of(localContext).showSnackBar(
        SnackBar(content: Text('Login error: $e')),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> googleLogin() async {
    try {
      setState(() => isLoading = true);

      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        setState(() => isLoading = false);
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential user =
          await FirebaseAuth.instance.signInWithCredential(credential);
      String uid = user.user!.uid;
      String email = user.user!.email ?? googleUser.email;

      await _syncUserWithBackend(uid, email);
      await AuthService().initializeUser();

      if (!mounted) return;
      final localContext = context;
      Navigator.pushReplacement(
        localContext,
        MaterialPageRoute(builder: (_) => const LandingPage()),
      );
    } catch (e) {
      if (!mounted) return;
      final localContext = context;
      ScaffoldMessenger.of(localContext).showSnackBar(
        SnackBar(content: Text('Google login error: $e')),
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
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: TextField(
        controller: controller,
        obscureText: isPasswordField ? !_passwordVisible : obscure,
        keyboardType: keyboardType,
        style: TextStyle(
          color: primaryBlue,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          labelText: label,
          labelStyle: TextStyle(
            color: primaryBlue,
            fontSize: 14,
            fontWeight: FontWeight.bold,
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

  void _showRoleSelectionDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            'Sign Up As',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF3466E9),
            ),
          ),
          content: const Text('Choose your role to continue'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SignupScreen(userType: 'employee'),
                  ),
                );
              },
              child: Text(
                'Employee',
                style: TextStyle(
                  color: primaryBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SignupScreen(userType: 'employer'),
                  ),
                );
              },
              child: Text(
                'Employer',
                style: TextStyle(
                  color: primaryBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryBlue,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 16),
                const CircleAvatar(
                  radius: 48,
                  backgroundImage: AssetImage("assets/logo.png"),
                ),
                const SizedBox(height: 12),
                const Text(
                  "Login",
                  style: TextStyle(
                    fontSize: 22,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: lightBg,
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: Column(
                    children: [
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
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: isLoading ? null : login,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Center(
                            child: isLoading
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child:
                                        CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Text(
                                    "LOGIN",
                                    style: TextStyle(
                                      color: primaryBlue,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: Divider(color: primaryBlue)),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 8.0),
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
                        onTap: isLoading ? null : googleLogin,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            border:
                                Border.all(color: primaryBlue, width: 1.5),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.g_mobiledata,
                                  size: 20, color: Color(0xFFEA4335)),
                              const SizedBox(width: 8),
                              Text(
                                "Continue with Google",
                                style: TextStyle(
                                  color: primaryBlue,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  "Don't have an account?",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () {
                    _showRoleSelectionDialog();
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Center(
                      child: Text(
                        "SIGN UP",
                        style: TextStyle(
                          color: primaryBlue,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
