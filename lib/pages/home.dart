import 'package:badges/badges.dart' as badges;
import 'package:booking_app/pages/detail_page.dart';
import 'package:booking_app/pages/favorites.dart';
import 'package:booking_app/services/database.dart';
import 'package:booking_app/services/responsive_utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:google_fonts/google_fonts.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final Databasemeethods _database = Databasemeethods();

  List<DocumentSnapshot> _hotels = [];
  List<DocumentSnapshot> _featuredHotels = [];
  Set<String> _favoriteHotelIds = {};

  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  String _selectedCategory = 'all';

  // Variables utilisateur
  String _userName = '';
  String _userId = '';
  int _bookingCount = 0;

  // Catégories de filtres
  final List<Map<String, dynamic>> _categories = [
    {'label': 'Tous', 'icon': Icons.all_inclusive, 'value': 'all'},
    {'label': 'Budget', 'icon': Icons.attach_money, 'value': 'budget'},
    {'label': 'Luxe', 'icon': Icons.diamond, 'value': 'luxury'},
    {'label': 'Populaire', 'icon': Icons.trending_up, 'value': 'popular'},
    {'label': 'Piscine', 'icon': Icons.pool, 'value': 'pool'},
    {'label': 'Plage', 'icon': Icons.beach_access, 'value': 'beach'},
  ];

  // Couleurs
  final Color _primaryColor = const Color(0xFF6A11CB);
  final Color _secondaryColor = const Color(0xFF2575FC);
  final Color _backgroundColor = const Color(0xFFF8F9FA);
  final Color _cardColor = Colors.white;
  final Color _textColor = const Color(0xFF333333);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // AppBar personnalisée supprimée
            // _buildCustomAppBar(),

            // Contenu principal
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section de bienvenue
                    _buildWelcomeSection(),

                    // Barre de recherche
                    _buildSearchSection(),

                    // Catégories
                    _buildCategories(),

                    // Hôtels en vedette
                    if (_featuredHotels.isNotEmpty) _buildFeaturedSection(),

                    // Liste des hôtels
                    _buildHotelList(),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      // Bouton flottant pour les favoris
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadHotels();
    _loadFavorites();
  }

  Widget _buildCategories() {
    return Padding(
      padding: ResponsiveUtils.getResponsivePadding(
        context,
        mobile: 16,
        tablet: 24,
        desktop: 32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Explorer par catégorie',
            style: GoogleFonts.poppins(
              fontSize: ResponsiveUtils.getResponsiveFontSize(context, 20),
              fontWeight: FontWeight.w600,
              color: _textColor,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: ResponsiveUtils.isDesktop(context) ? 110 : 90,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = _selectedCategory == category['value'];

                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedCategory = category['value']);
                    _filterByCategory(category['value']);
                  },
                  child: Container(
                    width: ResponsiveUtils.isDesktop(context) ? 90 : 75,
                    margin: const EdgeInsets.only(right: 12),
                    child: Column(
                      children: [
                        Container(
                          width: ResponsiveUtils.isDesktop(context) ? 65 : 55,
                          height: ResponsiveUtils.isDesktop(context) ? 65 : 55,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? _primaryColor.withOpacity(0.1)
                                : Colors.grey[100],
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: isSelected
                                  ? _primaryColor
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            category['icon'],
                            size: ResponsiveUtils.getResponsiveIconSize(
                              context,
                              26,
                            ),
                            color: isSelected
                                ? _primaryColor
                                : Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          category['label'],
                          style: GoogleFonts.inter(
                            fontSize: ResponsiveUtils.getResponsiveFontSize(
                              context,
                              11,
                            ),
                            color: isSelected
                                ? _primaryColor
                                : Colors.grey[600],
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(Icons.hotel_class, size: 100, color: Colors.grey[300]),
          const SizedBox(height: 20),
          Text(
            'Aucun hôtel disponible',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Essayez de modifier vos critères de recherche',
            style: GoogleFonts.inter(fontSize: 15, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _clearFilters,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Réinitialiser les filtres'),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedSection() {
    return Padding(
      padding: ResponsiveUtils.getResponsivePadding(
        context,
        mobile: 16,
        tablet: 24,
        desktop: 32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Nos meilleures offres',
                style: GoogleFonts.poppins(
                  fontSize: ResponsiveUtils.getResponsiveFontSize(context, 20),
                  fontWeight: FontWeight.w600,
                  color: _textColor,
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedCategory = 'popular';
                    _filterByCategory('popular');
                  });
                },
                child: Text(
                  'Tout voir',
                  style: GoogleFonts.inter(
                    fontSize: ResponsiveUtils.getResponsiveFontSize(
                      context,
                      14,
                    ),
                    color: _primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: ResponsiveUtils.isDesktop(context) ? 320 : 280,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _featuredHotels.length,
              itemBuilder: (context, index) {
                final hotel = _featuredHotels[index];
                final data = hotel.data() as Map<String, dynamic>;
                final hotelId = hotel.id;
                final isFavorite = _favoriteHotelIds.contains(hotelId);

                return _buildHotelCard(hotelId, data, isFavorite);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingActionButton() {
    return FloatingActionButton.extended(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => FavoritesPage(userId: _userId),
          ),
        );
      },
      backgroundColor: _primaryColor,
      foregroundColor: Colors.white,
      icon: badges.Badge(
        position: badges.BadgePosition.topEnd(top: -8, end: -8),
        badgeContent: Text(
          _favoriteHotelIds.length.toString(),
          style: const TextStyle(color: Colors.white, fontSize: 10),
        ),
        child: const Icon(Icons.favorite_border),
      ),
      label: const Text('Favoris'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
    );
  }

  Widget _buildHotelCard(
    String hotelId,
    Map<String, dynamic> data,
    bool isFavorite, {
    bool isListItem = false,
  }) {
    final double cardWidth = isListItem
        ? (ResponsiveUtils.isMobile(context) ? 260 : double.infinity)
        : (ResponsiveUtils.isDesktop(context) ? 280 : 220);

    return GestureDetector(
      onTap: () => _viewHotelDetails(hotelId, data),
      child: Container(
        width: cardWidth,
        margin: EdgeInsets.only(
          right: isListItem && ResponsiveUtils.isMobile(context) ? 16 : 0,
          bottom: !ResponsiveUtils.isMobile(context) ? 16 : 0,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(25),
            boxShadow: [
              BoxShadow(
                color: _primaryColor.withOpacity(0.08),
                blurRadius: 20,
                spreadRadius: 2,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(25),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image Section
                Stack(
                  children: [
                    Container(
                      height: isListItem
                          ? 180
                          : (ResponsiveUtils.isDesktop(context) ? 180 : 140),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        image:
                            data['imageUrl'] != null &&
                                data['imageUrl'].toString().isNotEmpty
                            ? DecorationImage(
                                image: NetworkImage(data['imageUrl']),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child:
                          data['imageUrl'] == null ||
                              data['imageUrl'].toString().isEmpty
                          ? Icon(Icons.hotel, size: 50, color: Colors.grey[300])
                          : null,
                    ),
                    // Gradient overlay on image
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity(0.1),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Favorite button
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.85),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: IconButton(
                          onPressed: () => _toggleFavorite(hotelId, data),
                          icon: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite ? Colors.red : Colors.grey[600],
                            size: 20,
                          ),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(8),
                        ),
                      ),
                    ),
                    // Price Badge
                    Positioned(
                      bottom: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _primaryColor,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: _primaryColor.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Text(
                          '${data['nightlyRate'] ?? '99'}€',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                // Content Section
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              data['hotelName'] ?? data['name'] ?? 'Hôtel',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _textColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          /*
                              const Icon(
                                Icons.star,
                                color: Colors.amber,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${data['rating'] ?? '4.5'}',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: _textColor,
                                ),
                              ),
                              */
                          // Affichage des étoiles
                          Row(
                            children: [
                              IgnorePointer(
                                child: RatingBar.builder(
                                  initialRating:
                                      double.tryParse(
                                        data['rating']?.toString() ?? '0.0',
                                      ) ??
                                      4.5,
                                  minRating: 1,
                                  direction: Axis.horizontal,
                                  allowHalfRating: true,
                                  itemCount: 5,
                                  itemSize: 14,
                                  itemBuilder: (context, _) => const Icon(
                                    Icons.star,
                                    color: Colors.amber,
                                  ),
                                  onRatingUpdate: (rating) {},
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '(${data['rating'] ?? '0.0'})',
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 14,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              data['address'] ??
                                  data['location'] ??
                                  'Monastir, Tunisie',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Colors.grey[500],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _buildSmallAmenity(Icons.wifi),
                          _buildSmallAmenity(Icons.pool),
                          _buildSmallAmenity(Icons.restaurant),
                          const Spacer(),
                          Text(
                            '${data['nightlyRate'] ?? '99'}€ Par nuit',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: Colors.grey[400],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHotelList() {
    if (_isLoading) {
      return Padding(
        padding: const EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator(color: _primaryColor)),
      );
    }

    if (_hotels.isEmpty) {
      return _buildEmptyState();
    }

    return Padding(
      padding: ResponsiveUtils.getResponsivePadding(
        context,
        mobile: 16,
        tablet: 24,
        desktop: 32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Explorez nos hôtels',
                style: GoogleFonts.poppins(
                  fontSize: ResponsiveUtils.getResponsiveFontSize(context, 20),
                  fontWeight: FontWeight.w600,
                  color: _textColor,
                ),
              ),
              TextButton(
                onPressed: _viewAllHotels,
                child: Text(
                  'Voir tout',
                  style: GoogleFonts.inter(
                    fontSize: ResponsiveUtils.getResponsiveFontSize(
                      context,
                      14,
                    ),
                    color: _primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (ResponsiveUtils.isMobile(context))
            SizedBox(
              height: 340,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _hotels.length,
                itemBuilder: (context, index) {
                  final hotel = _hotels[index];
                  final data = hotel.data() as Map<String, dynamic>;
                  final hotelId = hotel.id;
                  final isFavorite = _favoriteHotelIds.contains(hotelId);

                  return _buildHotelCard(
                    hotelId,
                    data,
                    isFavorite,
                    isListItem: true,
                  );
                },
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: ResponsiveUtils.isDesktop(context) ? 3 : 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: ResponsiveUtils.isDesktop(context)
                    ? 0.75
                    : 0.8,
              ),
              itemCount: _hotels.length,
              itemBuilder: (context, index) {
                final hotel = _hotels[index];
                final data = hotel.data() as Map<String, dynamic>;
                final hotelId = hotel.id;
                final isFavorite = _favoriteHotelIds.contains(hotelId);

                return _buildHotelCard(
                  hotelId,
                  data,
                  isFavorite,
                  isListItem: true,
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildSearchSection() {
    return Padding(
      padding: ResponsiveUtils.getResponsivePadding(
        context,
        mobile: 16,
        tablet: 24,
        desktop: 32,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Rechercher un hôtel, une destination...',
            hintStyle: GoogleFonts.inter(color: Colors.grey[500]),
            prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                      _loadHotels();
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 16,
              horizontal: 20,
            ),
          ),
          onChanged: (value) {
            _searchHotels(value);
          },
        ),
      ),
    );
  }

  Widget _buildSmallAmenity(IconData icon) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 14, color: _primaryColor.withOpacity(0.7)),
    );
  }

  Widget _buildStatItem({
    required String value,
    required String label,
    required IconData icon,
  }) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(ResponsiveUtils.isDesktop(context) ? 14 : 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(
            icon,
            size: ResponsiveUtils.getResponsiveIconSize(context, 24),
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: ResponsiveUtils.getResponsiveFontSize(context, 18),
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: ResponsiveUtils.getResponsiveFontSize(context, 12),
            color: Colors.white.withOpacity(0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildWelcomeSection() {
    final currentHour = DateTime.now().hour;
    String greeting = 'Bonjour';

    if (currentHour < 12) {
      greeting = 'Bonjour';
    } else if (currentHour < 18) {
      greeting = 'Bon après-midi';
    } else {
      greeting = 'Bonsoir';
    }

    return Container(
      padding: ResponsiveUtils.getResponsivePadding(
        context,
        mobile: 20,
        tablet: 30,
        desktop: 40,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_primaryColor, _secondaryColor],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$greeting, $_userName 👋',
            style: GoogleFonts.poppins(
              fontSize: ResponsiveUtils.getResponsiveFontSize(context, 28),
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Trouvez l\'hôtel parfait pour votre prochain séjour',
            style: GoogleFonts.inter(
              fontSize: ResponsiveUtils.getResponsiveFontSize(context, 16),
              color: Colors.white.withOpacity(0.9),
            ),
          ),
          const SizedBox(height: 20),

          // Statistiques rapides
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                value: '${_hotels.length}',
                label: 'Hôtels',
                icon: Icons.hotel,
              ),
              _buildStatItem(
                value: '${_favoriteHotelIds.length}',
                label: 'Favoris',
                icon: Icons.favorite,
              ),
              _buildStatItem(
                value: '$_bookingCount',
                label: 'Réservations',
                icon: Icons.bookmark,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _clearFilters() {
    setState(() {
      _selectedCategory = 'all';
      _searchController.clear();
    });
    _loadHotels();
  }

  void _filterByCategory(String category) {
    if (category == 'all') {
      _loadHotels();
      return;
    }

    List<DocumentSnapshot> filtered = List.from(_hotels);

    switch (category) {
      case 'budget':
        filtered = filtered.where((hotel) {
          final data = hotel.data() as Map<String, dynamic>;
          return (data['nightlyRate'] ?? 0.0) <= 100;
        }).toList();
        break;
      case 'luxury':
        filtered = filtered.where((hotel) {
          final data = hotel.data() as Map<String, dynamic>;
          return (data['nightlyRate'] ?? 0.0) >= 200;
        }).toList();
        break;
      case 'popular':
        filtered = filtered.where((hotel) {
          final data = hotel.data() as Map<String, dynamic>;
          return (data['totalBookings'] ?? 0) > 10;
        }).toList();
        break;
      default:
        // Other categories filter by name/amenities if applicable
        break;
    }

    setState(() {
      _hotels = filtered;
    });
  }

  Future<void> _loadBookingCount() async {
    if (_userId.isEmpty) return;
    try {
      final bookings = await _database.getUserBookings(_userId);
      if (mounted) {
        setState(() {
          _bookingCount = bookings.length;
        });
      }
    } catch (e) {
      debugPrint('Error loading booking count: $e');
    }
  }

  Future<void> _loadFavorites() async {
    try {
      if (_userId.isEmpty) return;
      final favorites = await _database.getUserFavorites(_userId);
      if (mounted) {
        setState(() {
          _favoriteHotelIds = Set.from(favorites.map((doc) => doc.id));
        });
      }
    } catch (e) {
      debugPrint('Error loading favorites: $e');
    }
  }

  Future<void> _loadHotels() async {
    if (mounted) setState(() => _isLoading = true);

    try {
      final allHotels = await _database.getAllHotels();
      final featured = allHotels.where((hotel) {
        final data = hotel.data() as Map<String, dynamic>;
        return (data['rating'] ?? 0.0) >= 4.5;
      }).toList();

      if (mounted) {
        setState(() {
          _hotels = allHotels;
          _featuredHotels = featured.take(5).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading hotels: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur de chargement des hôtels'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadUserData() async {
    final user = _auth.currentUser;
    if (user != null) {
      String name = '';
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists) {
          final data = doc.data() as Map<String, dynamic>;
          final first = data['firstName'] as String? ?? '';
          final last = data['lastName'] as String? ?? '';
          name = '$first $last'.trim();
        }
      } catch (e) {
        debugPrint('Error fetching user: $e');
      }

      if (name.isEmpty && user.displayName != null) {
        name = user.displayName!;
      }

      if (mounted) {
        setState(() {
          _userName = name.isNotEmpty ? name : 'Utilisateur';
          _userId = user.uid;
        });
        _loadFavorites();
        _loadBookingCount();
      }
    }
  }

  Future<void> _searchHotels(String query) async {
    if (query.isEmpty) {
      _loadHotels();
      return;
    }

    if (mounted) setState(() => _isLoading = true);

    try {
      final results = await _database.searchHotels(query);
      if (mounted) {
        setState(() {
          _hotels = results;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error searching hotels: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleFavorite(
    String hotelId,
    Map<String, dynamic> hotelData,
  ) async {
    try {
      if (_userId.isEmpty) return;

      if (_favoriteHotelIds.contains(hotelId)) {
        await _database.removeFromFavorites(_userId, hotelId);
        if (mounted) {
          setState(() => _favoriteHotelIds.remove(hotelId));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Retiré des favoris'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } else {
        await _database.addToFavorites(_userId, hotelId, hotelData);
        if (mounted) {
          setState(() => _favoriteHotelIds.add(hotelId));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ajouté aux favoris'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error toggling favorite: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _viewAllHotels() {
    setState(() {
      _selectedCategory = 'all';
      _loadHotels();
    });
  }

  Future<void> _viewHotelDetails(
    String hotelId,
    Map<String, dynamic> data,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HotelDetailsPage(
          hotelData: data,
          hotelId: hotelId,
          userId: _userId,
        ),
      ),
    );
    _loadFavorites();
  }
}
