import 'package:booking_app/hotelowner/owner_home.dart';
import 'package:booking_app/pages/bottomnav.dart';
import 'package:booking_app/pages/onboarding.dart';
import 'package:booking_app/pages/sign_up.dart';
import 'package:booking_app/services/responsive_utils.dart';
import 'package:booking_app/services/shared_pref.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _rememberMe = true;

  // Colors
  final _primaryColor = Color(0xFF6A11CB);
  final _secondaryColor = Color(0xFF2575FC);
  final _backgroundColor = Color(0xFFF8F9FA);
  final _errorColor = Color(0xFFF44336);
  final _successColor = Color(0xFF4CAF50);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: SafeArea(
          child: SingleChildScrollView(
            child: Container(
              padding: ResponsiveUtils.getResponsivePadding(
                context,
                mobile: 24,
                tablet: 40,
                desktop: 60,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Back Button
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.arrow_back, color: Colors.grey[700]),
                  ),
                  SizedBox(height: 20),

                  // Header
                  Text(
                    'Content de vous revoir 👋',
                    style: GoogleFonts.poppins(
                      fontSize: ResponsiveUtils.getResponsiveFontSize(
                        context,
                        32,
                      ),
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[900],
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Connectez-vous à votre compte pour continuer',
                    style: GoogleFonts.inter(
                      fontSize: ResponsiveUtils.getResponsiveFontSize(
                        context,
                        16,
                      ),
                      color: Colors.grey[600],
                    ),
                  ),
                  SizedBox(height: 40),

                  // Lottie Animation
                  Center(
                    child: SizedBox(
                      height: ResponsiveUtils.isDesktop(context)
                          ? 280
                          : ResponsiveUtils.isTablet(context)
                          ? 230
                          : 200,
                      child: Lottie.asset(
                        'assets/lottie/login.json',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  SizedBox(height: 40),

                  // Email Field
                  _buildTextField(
                    controller: _emailCtrl,
                    label: 'Adresse email',
                    hint: 'exemple@email.com',
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  SizedBox(height: 20),

                  // Password Field
                  _buildPasswordField(),
                  SizedBox(height: 16),

                  // Remember Me & Forgot Password
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: _rememberMe,
                            onChanged: (value) {
                              setState(() => _rememberMe = value ?? false);
                            },
                            activeColor: _primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          Text(
                            'Se souvenir de moi',
                            style: GoogleFonts.inter(
                              color: Colors.grey[700],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: _resetPassword,
                        child: Text(
                          'Mot de passe oublié ?',
                          style: GoogleFonts.inter(
                            color: _primaryColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 32),

                  // Login Button
                  SizedBox(
                    width: double.infinity,
                    height: ResponsiveUtils.getResponsiveButtonHeight(context),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_primaryColor, _secondaryColor],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(
                          ResponsiveUtils.getResponsiveBorderRadius(context),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _primaryColor.withOpacity(0.3),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _userLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              ResponsiveUtils.getResponsiveBorderRadius(
                                context,
                              ),
                            ),
                          ),
                          elevation: 0,
                        ),
                        child: _isLoading
                            ? SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                'Se connecter',
                                style: GoogleFonts.inter(
                                  fontSize:
                                      ResponsiveUtils.getResponsiveFontSize(
                                        context,
                                        16,
                                      ),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ),
                  SizedBox(height: 24),

                  // Sign Up Link
                  Center(
                    child: GestureDetector(
                      onTap: _isLoading
                          ? null
                          : () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const SignUp(),
                                ),
                              );
                            },
                      child: RichText(
                        text: TextSpan(
                          text: 'Pas encore de compte ? ',
                          style: GoogleFonts.inter(
                            color: Colors.grey[600],
                            fontSize: 15,
                          ),
                          children: [
                            TextSpan(
                              text: 'S\'inscrire',
                              style: GoogleFonts.inter(
                                color: _primaryColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mot de passe',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: 8),
        TextField(
          controller: _passCtrl,
          obscureText: _obscurePassword,
          decoration: InputDecoration(
            hintText: 'Entrez votre mot de passe',
            hintStyle: GoogleFonts.inter(color: Colors.grey[400]),
            prefixIcon: Icon(Icons.lock_outline, color: Colors.grey[500]),
            suffixIcon: IconButton(
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                color: Colors.grey[500],
              ),
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _primaryColor, width: 2),
            ),
            contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          ),
          style: GoogleFonts.inter(fontSize: 15),
          onChanged: (value) {
            setState(() {});
          },
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(color: Colors.grey[400]),
            prefixIcon: Icon(icon, color: Colors.grey[500]),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _primaryColor, width: 2),
            ),
            contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          ),
          style: GoogleFonts.inter(fontSize: 15),
          onChanged: (value) {
            setState(() {});
          },
        ),
      ],
    );
  }

  Future<void> _resetPassword() async {
    if (_emailCtrl.text.isEmpty) {
      _showError(
        "Veuillez entrer votre email pour réinitialiser le mot de passe",
      );
      return;
    }

    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    if (!emailRegex.hasMatch(_emailCtrl.text.trim())) {
      _showError("Format d'email invalide");
      return;
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Réinitialisation du mot de passe"),
          content: Text(
            "Un email de réinitialisation sera envoyé à ${_emailCtrl.text}. "
            "Voulez-vous continuer ?",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Annuler"),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                setState(() => _isLoading = true);

                try {
                  await FirebaseAuth.instance.sendPasswordResetEmail(
                    email: _emailCtrl.text.trim(),
                  );

                  _showSuccess(
                    "Email de réinitialisation envoyé ! "
                    "Vérifiez votre boîte de réception.",
                  );
                } catch (e) {
                  _showError("Erreur: ${e.toString()}");
                } finally {
                  setState(() => _isLoading = false);
                }
              },
              child: Text("Envoyer"),
            ),
          ],
        );
      },
    );
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error_outline, color: Colors.white),
              SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: _errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  void _showSuccess(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: _successColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _userLogin() async {
    // Validation
    if (_emailCtrl.text.isEmpty) {
      _showError("Veuillez entrer votre email");
      return;
    }
    if (_passCtrl.text.isEmpty) {
      _showError("Veuillez entrer votre mot de passe");
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Connexion avec Firebase Auth
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
            email: _emailCtrl.text.trim(),
            password: _passCtrl.text,
          );

      // 2. Vérifier l'email
      final user = userCredential.user;
      if (user == null) throw Exception("Utilisateur non trouvé");

      /*
      if (!user.emailVerified) {
        // Demander la vérification
        _showEmailVerificationDialog(user);
        return;
      }
      */

      // 3. Récupérer les informations de l'utilisateur
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;

        // 4. Sauvegarder les informations locales
        await SharedPreferenceHelper().saveUserData(
          name: userData['name'] ?? user.displayName ?? "",
          email: user.email ?? "",
          userId: user.uid,
          role: userData['role'] ?? 'client',
        );

        // 5. Message de succès
        _showSuccess("Connexion réussie !");

        // 6. Attendre un peu pour que l'utilisateur voie le message
        await Future.delayed(const Duration(milliseconds: 1500));

        // 7. Naviguer vers la page appropriée
        final role = userData['role'];

        if (role == null || role.isEmpty) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => OnboardingPage()),
            (route) => false,
          );
        } else if (role == 'owner') {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => OwnerHome()),
            (route) => false,
          );
        } else {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => BottomNav()),
            (route) => false,
          );
        }
      } else {
        // Créer un document utilisateur s'il n'existe pas
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'userId': user.uid,
          'email': user.email,
          'name': user.displayName ?? "",
          'role': 'client',
          'createdAt': DateTime.now(),
          'updatedAt': DateTime.now(),
        });

        await SharedPreferenceHelper().saveUserData(
          name: user.displayName ?? "",
          email: user.email ?? "",
          userId: user.uid,
          role: 'client',
        );

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => BottomNav()),
          (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = "Une erreur est survenue. Veuillez réessayer.";

      if (e.code == 'user-not-found') {
        errorMessage = "Aucun compte trouvé avec cet email";
      } else if (e.code == 'wrong-password') {
        errorMessage = "Mot de passe incorrect";
      } else if (e.code == 'invalid-email') {
        errorMessage = "Adresse email invalide";
      } else if (e.code == 'user-disabled') {
        errorMessage = "Ce compte a été désactivé";
      } else if (e.code == 'too-many-requests') {
        errorMessage = "Trop de tentatives. Réessayez plus tard";
      } else if (e.code == 'network-request-failed') {
        errorMessage = "Erreur réseau. Vérifiez votre connexion";
      } else if (e.code == 'operation-not-allowed') {
        errorMessage = "Cette méthode de connexion n'est pas autorisée";
      }

      _showError(errorMessage);
    } catch (e) {
      _showError("Erreur: ${e.toString()}");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

// Extension pour SharedPreferenceHelper
extension SharedPrefHelper on SharedPreferenceHelper {
  Future<void> saveUserData({
    required String name,
    required String email,
    required String userId,
    required String role,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', name);
    await prefs.setString('user_email', email);
    await prefs.setString('user_id', userId);
    await prefs.setString('user_role', role);
  }
}
