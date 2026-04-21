import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme_provider.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool obscure = true;
  bool isPressed = false;
  bool isLoading = false;
  int focusedIndex = -1;

  @override
  Widget build(BuildContext context) {

    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      body: Stack(
        children: [

          /// 🌌 BACKGROUND
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: themeProvider.isDark
                    ? [
                        Color(0xFF020617),
                        Color(0xFF0B1120),
                      ]
                    : [
                        Color(0xFFF8FAFC),
                        Color(0xFFE2E8F0),
                      ],
              ),
            ),
          ),

          /// 💡 LIGHT EFFECT
          Positioned(
            top: -120,
            left: -100,
            child: radialGlow(400),
          ),

          Positioned(
            bottom: -150,
            right: -120,
            child: radialGlow(500),
          ),

          /// 🔥 CARD
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                child: Container(
                  width: 370,
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: themeProvider.isDark
                        ? Colors.white.withOpacity(0.03)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                        color: themeProvider.isDark
                            ? Colors.white10
                            : Colors.black12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [

                      Text(
                        "Bienvenue",
                        style: TextStyle(
                          color: themeProvider.isDark
                              ? Colors.white
                              : Color(0xFF2D3436), // Soft Charcoal
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        "Connexion sécurisée",
                        style: TextStyle(
                          color: themeProvider.isDark
                              ? Colors.white38
                              : Color(0xFF636E72), // Medium Charcoal
                        ),
                      ),

                      const SizedBox(height: 35),

                      /// EMAIL
                      field(
                        index: 0,
                        controller: emailController,
                        hint: "Email",
                        icon: Icons.mail_outline,
                        themeProvider: themeProvider,
                      ),

                      const SizedBox(height: 18),

                      /// PASSWORD
                      field(
                        index: 1,
                        controller: passwordController,
                        hint: "Mot de passe",
                        icon: Icons.lock_outline,
                        isPassword: true,
                        themeProvider: themeProvider,
                      ),

                      const SizedBox(height: 10),

                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          "Mot de passe oublié ?",
                          style: TextStyle(
                            color: themeProvider.isDark
                                ? Colors.white38
                                : Color(0xFF636E72), // Medium Charcoal
                          ),
                        ),
                      ),

                      const SizedBox(height: 28),

                      /// LOGIN BUTTON
                      GestureDetector(
                        onTapDown: (_) => setState(() => isPressed = true),
                        onTapUp: (_) => setState(() => isPressed = false),
                        onTapCancel: () => setState(() => isPressed = false),
                        onTap: isLoading ? null : _login,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          height: 55,
                          transform: Matrix4.identity()
                            ..scale(isPressed ? 0.96 : 1),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFFF6B6B), // Vibrant Coral
                                Color(0xFFFF8E53), // Orange Pink
                              ],
                            ),
                          ),
                          child: Center(
                            child: isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : const Text(
                                    "Se connecter",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      /// REGISTER LINK
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text("Pas de compte ? ",
                              style: TextStyle(
                                  color: themeProvider.isDark
                                      ? Colors.white54
                                      : Color(0xFF636E72))),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => RegisterScreen()),
                              );
                            },
                            child: Text(
                              "S'inscrire",
                              style: TextStyle(
                                color: Color(0xFFFF6B6B), // Vibrant Coral
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          /// 🌗 THEME BUTTON (FINAL FIX 🔥)
          Positioned(
            top: 40,
            right: 20,
            child: SafeArea(
              child: GestureDetector(
                onTap: () {
                  themeProvider.toggleTheme();
                },
                child: Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    themeProvider.isDark
                        ? Icons.light_mode
                        : Icons.dark_mode,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 🔐 LOGIN LOGIC
  Future<void> _login() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez remplir tous les champs.")),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final credential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      final uid = credential.user!.uid;

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      final role = doc.data()?['role'] ?? 'client';

      if (!mounted) return;

      if (role == 'admin') {
        Navigator.pushReplacementNamed(context, '/admin_dashboard');
      } else if (role == 'entreprise') {
        final status = doc.data()?['status'] ?? 'pending';
        if (status == 'active') {
          Navigator.pushReplacementNamed(context, '/business_dashboard');
        } else {
          Navigator.pushReplacementNamed(context, '/waiting_approval');
        }
      } else {
        Navigator.pushReplacementNamed(context, '/home');
      }
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = "Aucun compte trouvé pour cet email.";
          break;
        case 'wrong-password':
          message = "Mot de passe incorrect.";
          break;
        case 'invalid-email':
          message = "Email invalide.";
          break;
        case 'user-disabled':
          message = "Ce compte est désactivé.";
          break;
        default:
          message = "Erreur : ${e.message}";
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Erreur inattendue : $e"),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  /// LIGHT
  Widget radialGlow(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Color(0xFFFF6B6B).withOpacity(0.6), // Coral Glow
            Colors.transparent,
          ],
        ),
      ),
    );
  }

  /// FIELD
  Widget field({
    required int index,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required ThemeProvider themeProvider,
    bool isPassword = false,
  }) {
    bool isFocused = focusedIndex == index;

    return Focus(
      onFocusChange: (value) {
        setState(() {
          focusedIndex = value ? index : -1;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: themeProvider.isDark
              ? Colors.white.withOpacity(0.05)
              : Color(0xFFFFF9F5),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isFocused
                ? Color(0xFFFF6B6B) // Coral focus
                : Colors.transparent,
          ),
        ),
        child: TextField(
          controller: controller,
          obscureText: isPassword ? obscure : false,
          style: TextStyle(
              color: themeProvider.isDark
                  ? Colors.white
                  : Colors.black),
          decoration: InputDecoration(
            icon: Icon(icon,
                color: themeProvider.isDark
                    ? Colors.white70
                    : Colors.grey),
            hintText: hint,
            hintStyle: TextStyle(
                color: themeProvider.isDark
                    ? Colors.white38
                    : Colors.grey),
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }
}