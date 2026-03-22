import 'package:booking_app/pages/booking.dart';
import 'package:booking_app/pages/favorites.dart';
import 'package:booking_app/pages/home.dart';
import 'package:booking_app/pages/profile.dart';
import 'package:booking_app/pages/search.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BottomNav extends StatefulWidget {
  const BottomNav({super.key});

  @override
  State<BottomNav> createState() => _BottomNavState();
}

class _BottomNavState extends State<BottomNav> {
  int _currentIndex = 0;
  late List<Widget> _pages;

  // Variables pour les badges
  int _unreadNotifications = 0;
  int _favoriteCount = 0;
  int _bookingCount = 0;

  // Couleurs
  final Color _primaryColor = Color(0xFF6A11CB);
  final Color _secondaryColor = Color(0xFF2575FC);
  final Color _backgroundColor = Colors.white;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: Offset(0, -5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() => _currentIndex = index);
              if (index == 4) {
                setState(() => _unreadNotifications = 0);
              }
            },
            type: BottomNavigationBarType.fixed,
            backgroundColor: _backgroundColor,
            selectedItemColor: _primaryColor,
            unselectedItemColor: Colors.grey[600],
            selectedLabelStyle: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: GoogleFonts.inter(fontSize: 12),
            showSelectedLabels: true,
            showUnselectedLabels: true,
            elevation: 10,
            items: _buildNavItems(),
          ),
        ),
      ),
      // Floating Action Button pour une action centrale si nécessaire
      floatingActionButton: null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  @override
  void initState() {
    super.initState();
    _initializePages();

    _loadCounts();
  }

  BottomNavigationBarItem _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int badgeCount,
  }) {
    return BottomNavigationBarItem(
      icon: Stack(
        children: [
          Icon(icon, size: 24),
          if (badgeCount > 0)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                padding: EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1),
                ),
                constraints: BoxConstraints(minWidth: 16, minHeight: 16),
                child: Text(
                  badgeCount > 9 ? '9+' : '$badgeCount',
                  style: GoogleFonts.inter(
                    fontSize: 8,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
      activeIcon: Stack(
        children: [
          Icon(activeIcon, size: 24, color: _primaryColor),
          if (badgeCount > 0)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                padding: EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1),
                ),
                constraints: BoxConstraints(minWidth: 16, minHeight: 16),
                child: Text(
                  badgeCount > 9 ? '9+' : '$badgeCount',
                  style: GoogleFonts.inter(
                    fontSize: 8,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
      label: label,
    );
  }

  List<BottomNavigationBarItem> _buildNavItems() {
    return [
      _buildNavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home,
        label: 'Accueil',
        badgeCount: 0,
      ),
      _buildNavItem(
        icon: Icons.search_outlined,
        activeIcon: Icons.search,
        label: 'Recherche',
        badgeCount: 0,
      ),
      _buildNavItem(
        icon: Icons.bookmark_outline,
        activeIcon: Icons.bookmark,
        label: 'Réservations',
        badgeCount: _bookingCount,
      ),
      _buildNavItem(
        icon: Icons.favorite_outline,
        activeIcon: Icons.favorite,
        label: 'Favoris',
        badgeCount: _favoriteCount,
      ),
      _buildNavItem(
        icon: Icons.person_outline,
        activeIcon: Icons.person,
        label: 'Profil',
        badgeCount: _unreadNotifications,
      ),
    ];
  }

  String _getUserId() {
    return FirebaseAuth.instance.currentUser?.uid ?? 'user_12345';
  }

  void _initializePages() {
    // Initialiser les pages sans dépendance à l'utilisateur
    _pages = [
      Home(),
      SearchPage(),
      BookingPage(),
      FavoritesPage(userId: _getUserId()),
      ProfilePage(),
    ];
  }

  Future<void> _loadCounts() async {
    final userId = _getUserId();

    // Listen to favorites count
    FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .snapshots()
        .listen((snapshot) {
          if (mounted) {
            setState(() {
              _favoriteCount = snapshot.docs.length;
            });
          }
        });

    // Listen to bookings count
    FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('bookings')
        .snapshots()
        .listen((snapshot) {
          if (mounted) {
            setState(() {
              _bookingCount = snapshot.docs.length;
            });
          }
        });

    // For notifications, we can keep simulated for now or connect if ready
    setState(() {
      _unreadNotifications = 1;
    });
  }
}
