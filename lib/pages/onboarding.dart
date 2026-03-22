import 'package:booking_app/hotelowner/owner_home.dart';
import 'package:booking_app/pages/bottomnav.dart';
import 'package:booking_app/services/shared_pref.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class OnboardingItem {
  final String title;
  final String description;
  final IconData icon; // Changed from String lottieAsset
  final Color color;

  OnboardingItem({
    required this.title,
    required this.description,
    required this.icon, // Changed from lottieAsset
    required this.color,
  });
}

class OnboardingPage extends StatefulWidget {
  final bool fromSignup;

  const OnboardingPage({super.key, this.fromSignup = false});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _roleSelected = false;
  String? _selectedRole; // 'owner' ou 'client'

  final List<OnboardingItem> _onboardingItems = [
    OnboardingItem(
      title: "Trouvez l'hôtel parfait",
      description:
          "Découvrez les meilleurs hôtels avec des prix compétitifs et des avis vérifiés",
      icon: Icons.search,
      color: Color(0xFF6A11CB),
    ),
    OnboardingItem(
      title: "Réservation facile & rapide",
      description:
          "Réservez en quelques clics avec notre système de paiement sécurisé",
      icon: Icons.check_circle_outline,
      color: Color(0xFF2575FC),
    ),
    OnboardingItem(
      title: "Gérez votre établissement",
      description:
          "Propriétaires : gérez vos chambres, réservations et revenus facilement",
      icon: Icons.business,
      color: Color(0xFF00B09B),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            if (!_roleSelected)
              Align(
                alignment: Alignment.topRight,
                child: TextButton(
                  onPressed: () => _skipOnboarding(),
                  child: Text(
                    'Passer',
                    style: TextStyle(
                      color: _onboardingItems[_currentPage].color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

            Expanded(
              child: !_roleSelected
                  ? _buildOnboardingContent()
                  : _buildRoleSelection(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _checkOnboardingStatus();
  }

  Widget _buildOnboardingContent() {
    return Column(
      children: [
        // Page View
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: _onboardingItems.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemBuilder: (context, index) {
              final item = _onboardingItems[index];
              return Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Icon Display
                    Expanded(
                      child: Container(
                        padding: EdgeInsets.all(30),
                        child: Icon(item.icon, size: 100, color: item.color),
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Title
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: item.color,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),

                    // Description
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        item.description,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),

        // Dots Indicator
        SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_onboardingItems.length, (index) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                height: 8,
                width: _currentPage == index ? 24 : 8,
                decoration: BoxDecoration(
                  color: _currentPage == index
                      ? _onboardingItems[_currentPage].color
                      : Colors.grey[300],
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        ),

        // Next/Get Started Button
        Padding(
          padding: const EdgeInsets.all(24.0),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                if (_currentPage < _onboardingItems.length - 1) {
                  _pageController.nextPage(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeInOut,
                  );
                } else {
                  setState(() => _roleSelected = true);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _onboardingItems[_currentPage].color,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 5,
                shadowColor: _onboardingItems[_currentPage].color.withValues(
                  alpha: 0.3,
                ),
              ),
              child: Text(
                _currentPage < _onboardingItems.length - 1
                    ? 'Continuer'
                    : 'Commencer',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRoleCard({
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : Colors.grey[200]!,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: color),
            ),
            SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            SizedBox(height: 8),
            Text(
              description,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 12),
            if (isSelected) Icon(Icons.check_circle, color: color, size: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleSelection() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Title
          Text(
            'Choisissez votre rôle',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF6A11CB),
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Comment souhaitez-vous utiliser l\'application ?',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 40),

          // Role Cards
          Row(
            children: [
              Expanded(
                child: _buildRoleCard(
                  title: 'Client',
                  description: 'Je veux réserver un hôtel',
                  icon: Icons.person,
                  color: Color(0xFF2575FC),
                  isSelected: _selectedRole == 'client',
                  onTap: () => setState(() => _selectedRole = 'client'),
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: _buildRoleCard(
                  title: 'Propriétaire',
                  description: 'Je gère un hôtel',
                  icon: Icons.business,
                  color: Color(0xFF00B09B),
                  isSelected: _selectedRole == 'owner',
                  onTap: () => setState(() => _selectedRole = 'owner'),
                ),
              ),
            ],
          ),
          SizedBox(height: 40),

          // Continue Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _selectedRole != null ? _saveRoleAndContinue : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF6A11CB),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 5,
              ),
              child: Text(
                'Continuer',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),

          // Back Button
          TextButton(
            onPressed: () => setState(() => _roleSelected = false),
            child: Text(
              'Retour',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _checkOnboardingStatus() async {
    if (widget.fromSignup) return;

    final isOnboardingCompleted = await SharedPreferenceHelper()
        .getOnboardingCompleted();
    final role = await SharedPreferenceHelper().getUserRole();

    if (isOnboardingCompleted && role != null) {
      if (!mounted) return;
      if (role == 'owner') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const OwnerHome()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const BottomNav()),
        );
      }
    }
  }

  Future<void> _saveRoleAndContinue() async {
    if (_selectedRole == null) return;

    try {
      // Sauvegarder le rôle dans SharedPreferences
      await SharedPreferenceHelper().saveUserRole(_selectedRole!);

      // Mettre à jour le rôle dans Firestore si l'utilisateur est connecté
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({'role': _selectedRole, 'updatedAt': DateTime.now()});
      }

      // Naviguer vers la page appropriée
      if (!mounted) return;
      if (_selectedRole == 'owner') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const OwnerHome()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const BottomNav()),
        );
      }
    } catch (e) {
      debugPrint('Error saving role: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur lors de la sauvegarde du rôle'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _skipOnboarding() async {
    // Marquer l'onboarding comme terminé
    await SharedPreferenceHelper().setOnboardingCompleted(true);

    // Vérifier si l'utilisateur a déjà un rôle
    final role = await SharedPreferenceHelper().getUserRole();

    if (role != null) {
      if (!mounted) return;
      if (role == 'owner') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const OwnerHome()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const BottomNav()),
        );
      }
    } else {
      setState(() => _roleSelected = true);
    }
  }
}
