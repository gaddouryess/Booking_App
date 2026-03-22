import 'package:booking_app/hotelowner/owner_home.dart';
import 'package:booking_app/pages/bottomnav.dart';
import 'package:booking_app/services/responsive_utils.dart';
import 'package:booking_app/services/shared_pref.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Role selection screen shown after successful signup
/// Allows user to choose between Client and Owner roles
class RoleSelectionPage extends StatefulWidget {
  final String userId;
  final String userName;
  final String userEmail;

  const RoleSelectionPage({
    super.key,
    required this.userId,
    required this.userName,
    required this.userEmail,
  });

  @override
  State<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends State<RoleSelectionPage>
    with SingleTickerProviderStateMixin {
  String? _selectedRole;
  bool _isLoading = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  final Color _primaryColor = Color(0xFF6A11CB);
  final Color _secondaryColor = Color(0xFF2575FC);
  final Color _backgroundColor = Color(0xFFF8F9FA);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SingleChildScrollView(
            child: Container(
              padding: ResponsiveUtils.getResponsivePadding(
                context,
                mobile: 24,
                tablet: 40,
                desktop: 60,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    height: ResponsiveUtils.getResponsiveHeight(context, 5),
                  ),

                  // Lottie Animation
                  Center(
                    child: SizedBox(
                      height: ResponsiveUtils.isDesktop(context)
                          ? 300
                          : ResponsiveUtils.isTablet(context)
                          ? 250
                          : 200,
                      child: Lottie.asset(
                        'assets/lottie/signup.json',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),

                  SizedBox(
                    height: ResponsiveUtils.getResponsiveSpacing(context, 20),
                  ),

                  // Title
                  Text(
                    'Bienvenue ${widget.userName.split(' ').first} ! 🎉',
                    style: GoogleFonts.poppins(
                      fontSize: ResponsiveUtils.getResponsiveFontSize(
                        context,
                        28,
                      ),
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[900],
                    ),
                    textAlign: TextAlign.center,
                  ),

                  SizedBox(
                    height: ResponsiveUtils.getResponsiveSpacing(context, 12),
                  ),

                  Text(
                    'Comment souhaitez-vous utiliser notre plateforme ?',
                    style: GoogleFonts.inter(
                      fontSize: ResponsiveUtils.getResponsiveFontSize(
                        context,
                        16,
                      ),
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),

                  SizedBox(
                    height: ResponsiveUtils.getResponsiveSpacing(context, 40),
                  ),

                  // Role selection cards
                  ResponsiveUtils.isDesktop(context)
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: _buildRoleCard(
                                role: 'client',
                                title: 'Client',
                                description:
                                    'Rechercher et réserver des hôtels pour vos voyages',
                                icon: Icons.luggage,
                                gradient: LinearGradient(
                                  colors: [_primaryColor, _secondaryColor],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                            ),
                            SizedBox(width: 24),
                            Flexible(
                              child: _buildRoleCard(
                                role: 'owner',
                                title: 'Propriétaire',
                                description:
                                    'Gérer votre hôtel et vos réservations',
                                icon: Icons.business,
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFFFF6B6B),
                                    Color(0xFFFF8E53),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            _buildRoleCard(
                              role: 'client',
                              title: 'Client',
                              description:
                                  'Rechercher et réserver des hôtels pour vos voyages',
                              icon: Icons.luggage,
                              gradient: LinearGradient(
                                colors: [_primaryColor, _secondaryColor],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            SizedBox(height: 20),
                            _buildRoleCard(
                              role: 'owner',
                              title: 'Propriétaire',
                              description:
                                  'Gérer votre hôtel et vos réservations',
                              icon: Icons.business,
                              gradient: LinearGradient(
                                colors: [Color(0xFFFF6B6B), Color(0xFFFF8E53)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                          ],
                        ),

                  SizedBox(
                    height: ResponsiveUtils.getResponsiveSpacing(context, 30),
                  ),

                  // Continue button
                  if (_selectedRole != null)
                    SizedBox(
                      width: ResponsiveUtils.isDesktop(context)
                          ? 400
                          : double.infinity,
                      height: ResponsiveUtils.getResponsiveButtonHeight(
                        context,
                      ),
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _continueWithRole,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              ResponsiveUtils.getResponsiveBorderRadius(
                                context,
                              ),
                            ),
                          ),
                          elevation: 2,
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
                                'Continuer',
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

                  SizedBox(
                    height: ResponsiveUtils.getResponsiveSpacing(context, 16),
                  ),

                  // Skip button
                  TextButton(
                    onPressed: _isLoading
                        ? null
                        : () => _continueWithRole(skipToClient: true),
                    child: Text(
                      'Passer (continuer en tant que client)',
                      style: GoogleFonts.inter(
                        fontSize: ResponsiveUtils.getResponsiveFontSize(
                          context,
                          14,
                        ),
                        color: Colors.grey[600],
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
    _animationController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
  }

  Widget _buildRoleCard({
    required String role,
    required String title,
    required String description,
    required IconData icon,
    required Gradient gradient,
  }) {
    final isSelected = _selectedRole == role;
    final maxWidth = ResponsiveUtils.isDesktop(context)
        ? 400.0
        : double.infinity;

    return GestureDetector(
      onTap: () => setState(() => _selectedRole = role),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        constraints: BoxConstraints(maxWidth: maxWidth),
        padding: ResponsiveUtils.getResponsivePadding(
          context,
          mobile: 24,
          tablet: 28,
          desktop: 32,
        ),
        decoration: BoxDecoration(
          gradient: isSelected ? gradient : null,
          color: isSelected ? null : Colors.white,
          borderRadius: BorderRadius.circular(
            ResponsiveUtils.getResponsiveBorderRadius(context, desktop: 24),
          ),
          border: Border.all(
            color: isSelected ? Colors.transparent : Colors.grey[200]!,
            width: isSelected ? 0 : 2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? _primaryColor.withOpacity(0.3)
                  : Colors.black.withOpacity(0.05),
              blurRadius: isSelected ? 20 : 10,
              offset: Offset(0, isSelected ? 10 : 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(
                ResponsiveUtils.getResponsiveSpacing(context, 16),
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withOpacity(0.2)
                    : gradient.colors.first.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: ResponsiveUtils.getResponsiveIconSize(context, 48),
                color: isSelected ? Colors.white : gradient.colors.first,
              ),
            ),
            SizedBox(height: ResponsiveUtils.getResponsiveSpacing(context, 16)),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: ResponsiveUtils.getResponsiveFontSize(context, 22),
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : Colors.grey[800],
              ),
            ),
            SizedBox(height: ResponsiveUtils.getResponsiveSpacing(context, 8)),
            Text(
              description,
              style: GoogleFonts.inter(
                fontSize: ResponsiveUtils.getResponsiveFontSize(context, 14),
                color: isSelected
                    ? Colors.white.withOpacity(0.9)
                    : Colors.grey[600],
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            if (isSelected) ...[
              SizedBox(
                height: ResponsiveUtils.getResponsiveSpacing(context, 12),
              ),
              Icon(
                Icons.check_circle,
                color: Colors.white,
                size: ResponsiveUtils.getResponsiveIconSize(context, 28),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _continueWithRole({bool skipToClient = false}) async {
    final role = skipToClient ? 'client' : _selectedRole;

    if (role == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Veuillez sélectionner un rôle'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Update role in Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .update({'role': role, 'updatedAt': DateTime.now()});

      // Update role in SharedPreferences
      await SharedPreferenceHelper().saveUserData(
        name: widget.userName,
        email: widget.userEmail,
        userId: widget.userId,
        role: role,
      );

      // Navigate based on role
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => role == 'owner' ? OwnerHome() : BottomNav(),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }
}

// Extension helper for SharedPreferences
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
