import 'package:booking_app/pages/detail_page.dart';
import 'package:booking_app/services/database.dart';
import 'package:booking_app/services/responsive_utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<DocumentSnapshot> _searchResults = [];
  List<DocumentSnapshot> _popularHotels = [];
  List<String> _searchHistory = [];
  bool _isLoading = false;
  bool _showFilters = false;

  // Filtres
  double _minPrice = 0;
  double _maxPrice = 1000;
  int _minStars = 1;
  int _maxStars = 5;
  String _selectedSort = 'relevance';
  final List<String> _selectedAmenities = [];

  // Dates pour la recherche
  DateTime? _checkInDate;
  DateTime? _checkOutDate;
  final int _guests = 2;
  final int _rooms = 1;

  // Couleurs
  final Color _primaryColor = Color(0xFF6A11CB);
  final Color _backgroundColor = Color(0xFFF8F9FA);
  final Color _cardColor = Colors.white;

  List<DocumentSnapshot> _allHotels = []; // Cache all hotels

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // Filtres de dates et voyageurs supprimés
          // _buildQuickFilters(),

          // Barre de recherche et filtres
          _buildSearchSection(),

          // Résultats ou suggestions
          Expanded(
            child: _isLoading
                ? _buildLoadingState()
                : _searchResults.isNotEmpty
                ? _buildSearchResults()
                : _buildSuggestions(),
          ),
        ],
      ),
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
    _loadPopularHotels();
    _loadSearchHistory();
    _loadAllHotels(); // Load all hotels once
  }

  void _addToSearchHistory(String query) {
    if (!_searchHistory.contains(query)) {
      setState(() {
        _searchHistory.insert(0, query);
        if (_searchHistory.length > 10) {
          _searchHistory.removeLast();
        }
      });
    }
  }

  Future<void> _applyFilters() async {
    setState(() => _isLoading = true);

    try {
      // Appliquer les filtres aux résultats existants
      // ou effectuer une nouvelle recherche avec filtres
      final filtered = _searchResults.where((hotel) {
        final data = hotel.data() as Map<String, dynamic>;
        final price = data['nightlyRate'] ?? 0.0;
        final stars = data['stars'] ?? 1;

        return price >= _minPrice &&
            price <= _maxPrice &&
            stars >= _minStars &&
            stars <= _maxStars;
      }).toList();

      // Trier
      filtered.sort((a, b) {
        final aData = a.data() as Map<String, dynamic>;
        final bData = b.data() as Map<String, dynamic>;

        switch (_selectedSort) {
          case 'price_asc':
            return (aData['nightlyRate'] ?? 0.0).compareTo(
              bData['nightlyRate'] ?? 0.0,
            );
          case 'price_desc':
            return (bData['nightlyRate'] ?? 0.0).compareTo(
              aData['nightlyRate'] ?? 0.0,
            );
          case 'rating':
            return (bData['rating'] ?? 0.0).compareTo(aData['rating'] ?? 0.0);
          case 'stars':
            return (bData['stars'] ?? 1).compareTo(aData['stars'] ?? 1);
          default: // relevance
            return 0;
        }
      });

      setState(() {
        _searchResults = filtered;
        _showFilters = false;
      });
    } catch (e) {
      print('Error applying filters: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: Text(
        'Rechercher un hôtel',
        style: GoogleFonts.poppins(
          fontSize: ResponsiveUtils.getResponsiveFontSize(context, 20),
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      backgroundColor: _primaryColor,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.tune, color: Colors.white),
          onPressed: _toggleFilters,
        ),
      ],
    );
  }

  Widget _buildDestinationChip(String destination, IconData icon) {
    return ActionChip(
      label: Text(destination),
      avatar: Icon(icon, size: 16),
      onPressed: () {
        _searchController.text = destination;
        _performSearch(destination);
      },
    );
  }

  Widget _buildHotelCard(String hotelId, Map<String, dynamic> data) {
    final hotelName = data['hotelName'] ?? 'Hôtel sans nom';
    final price = data['nightlyRate'] ?? 0.0;
    final address = data['address'] ?? 'Adresse non spécifiée';
    final imageUrl = data['imageUrl'] ?? '';
    final stars = data['stars'] ?? 1;
    final rating = data['rating'] ?? 0.0;
    final reviewCount = data['reviewCount'] ?? 0;
    final amenities = List<String>.from(data['amenities'] ?? []);

    return Card(
      margin: EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: () => _viewHotelDetails(hotelId, data),
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                color: Colors.grey[200],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              color: _primaryColor,
                            ),
                          );
                        },
                      )
                    : Container(
                        color: Colors.blue[50],
                        child: Center(
                          child: Icon(
                            Icons.hotel,
                            size: 60,
                            color: Colors.blue[200],
                          ),
                        ),
                      ),
              ),
            ),

            // Contenu
            Padding(
              padding: ResponsiveUtils.getResponsivePadding(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nom et étoiles
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          hotelName,
                          style: GoogleFonts.poppins(
                            fontSize: ResponsiveUtils.getResponsiveFontSize(
                              context,
                              18,
                            ),
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(Icons.star, size: 16, color: Colors.amber),
                          SizedBox(width: 4),
                          Text(
                            '$stars étoiles',
                            style: GoogleFonts.inter(
                              fontSize: ResponsiveUtils.getResponsiveFontSize(
                                context,
                                12,
                              ),
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  // Adresse
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          address,
                          style: GoogleFonts.inter(
                            fontSize: ResponsiveUtils.getResponsiveFontSize(
                              context,
                              13,
                            ),
                            color: Colors.grey[600],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  // Note et avis
                  SizedBox(height: 12),
                  if (reviewCount > 0)
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.star,
                                size: 14,
                                color: Colors.amber[700],
                              ),
                              SizedBox(width: 4),
                              Text(
                                rating.toString(),
                                style: GoogleFonts.inter(
                                  fontSize:
                                      ResponsiveUtils.getResponsiveFontSize(
                                        context,
                                        13,
                                      ),
                                  fontWeight: FontWeight.bold,
                                  color: Colors.amber[900],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          '($reviewCount avis)',
                          style: GoogleFonts.inter(
                            fontSize: ResponsiveUtils.getResponsiveFontSize(
                              context,
                              12,
                            ),
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),

                  // Équipements
                  SizedBox(height: 12),
                  if (amenities.isNotEmpty)
                    SizedBox(
                      height: 30,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: amenities.length > 3 ? 3 : amenities.length,
                        itemBuilder: (context, index) {
                          return Container(
                            margin: EdgeInsets.only(right: 8),
                            padding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue[50],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              amenities[index],
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: Colors.blue[700],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                  // Prix et Bouton
                  SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '${price.toStringAsFixed(0)} MAD',
                                style: GoogleFonts.poppins(
                                  fontSize:
                                      ResponsiveUtils.getResponsiveFontSize(
                                        context,
                                        18,
                                      ),
                                  fontWeight: FontWeight.bold,
                                  color: _primaryColor,
                                ),
                              ),
                              Text(
                                ' / nuit',
                                style: GoogleFonts.inter(
                                  fontSize:
                                      ResponsiveUtils.getResponsiveFontSize(
                                        context,
                                        12,
                                      ),
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      ElevatedButton(
                        onPressed: () => _viewHotelDetails(hotelId, data),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Voir',
                          style: GoogleFonts.inter(
                            fontSize: ResponsiveUtils.getResponsiveFontSize(
                              context,
                              14,
                            ),
                            fontWeight: FontWeight.w600,
                          ),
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
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: _primaryColor),
          SizedBox(height: 20),
          Text(
            'Recherche en cours...',
            style: GoogleFonts.inter(fontSize: 16, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildPopularHotelCard(String hotelId, Map<String, dynamic> data) {
    final hotelName = data['hotelName'] ?? 'Hôtel sans nom';
    final price = data['nightlyRate'] ?? 0.0;
    final imageUrl = data['imageUrl'] ?? '';
    final rating = data['rating'] ?? 0.0;

    return Card(
      margin: EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: Colors.grey[200],
            image: imageUrl.isNotEmpty
                ? DecorationImage(
                    image: NetworkImage(imageUrl),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: imageUrl.isEmpty
              ? Icon(Icons.hotel, color: Colors.grey[400])
              : null,
        ),
        title: Text(
          hotelName,
          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (rating > 0)
              Row(
                children: [
                  Icon(Icons.star, size: 12, color: Colors.amber),
                  SizedBox(width: 4),
                  Text(
                    rating.toStringAsFixed(1),
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
          ],
        ),
        trailing: Text(
          '${price.toStringAsFixed(2)} €',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _primaryColor,
          ),
        ),
        onTap: () => _viewHotelDetails(hotelId, data),
      ),
    );
  }

  Widget _buildSearchResults() {
    if (ResponsiveUtils.isMobile(context)) {
      return ListView.builder(
        padding: ResponsiveUtils.getResponsivePadding(context),
        itemCount: _searchResults.length,
        itemBuilder: (context, index) {
          final hotel = _searchResults[index];
          final data = hotel.data() as Map<String, dynamic>;
          final hotelId = hotel.id;

          return _buildHotelCard(hotelId, data);
        },
      );
    } else {
      return GridView.builder(
        padding: ResponsiveUtils.getResponsivePadding(context),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: ResponsiveUtils.isDesktop(context) ? 3 : 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 0.8,
        ),
        itemCount: _searchResults.length,
        itemBuilder: (context, index) {
          final hotel = _searchResults[index];
          final data = hotel.data() as Map<String, dynamic>;
          final hotelId = hotel.id;

          return _buildHotelCard(hotelId, data);
        },
      );
    }
  }

  Widget _buildSearchSection() {
    return Container(
      padding: ResponsiveUtils.getResponsivePadding(context),
      decoration: BoxDecoration(
        color: _cardColor,
        border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
      ),
      child: Column(
        children: [
          // Barre de recherche
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Rechercher un hôtel, une destination...',
              prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchResults.clear();
                        });
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.grey[50],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: EdgeInsets.symmetric(
                vertical: 12,
                horizontal: 16,
              ),
            ),
            onChanged: (value) {
              if (value.isNotEmpty) {
                _performSearch(value);
              } else {
                setState(() {
                  _searchResults.clear();
                });
              }
            },
            onSubmitted: (value) {
              if (value.isNotEmpty) {
                _addToSearchHistory(value);
                _performSearch(value);
              }
            },
          ),
          SizedBox(height: 12),

          // Filtres avancés (si activés)
          if (_showFilters)
            Column(
              children: [
                // Prix
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Prix par nuit: ${_minPrice.toInt()} - ${_maxPrice.toInt()} EUR',
                      style: GoogleFonts.inter(
                        fontSize: ResponsiveUtils.getResponsiveFontSize(
                          context,
                          14,
                        ),
                        color: Colors.grey[700],
                      ),
                    ),
                    SizedBox(height: 8),
                    RangeSlider(
                      values: RangeValues(_minPrice, _maxPrice),
                      activeColor: _primaryColor,
                      min: 0,
                      max: 5000,
                      divisions: 50,
                      labels: RangeLabels(
                        '${_minPrice.toInt()} €',
                        '${_maxPrice.toInt()} €',
                      ),
                      onChanged: (values) {
                        setState(() {
                          _minPrice = values.start;
                          _maxPrice = values.end;
                        });
                      },
                    ),
                  ],
                ),
                SizedBox(height: 16),

                // Étoiles
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Étoiles: $_minStars - $_maxStars',
                      style: GoogleFonts.inter(
                        fontSize: ResponsiveUtils.getResponsiveFontSize(
                          context,
                          14,
                        ),
                        color: Colors.grey[700],
                      ),
                    ),
                    SizedBox(height: 8),
                    RangeSlider(
                      values: RangeValues(
                        _minStars.toDouble(),
                        _maxStars.toDouble(),
                      ),
                      min: 1,
                      max: 5,
                      divisions: 4,
                      labels: RangeLabels(
                        '$_minStars étoiles',
                        '$_maxStars étoiles',
                      ),
                      onChanged: (values) {
                        setState(() {
                          _minStars = values.start.toInt();
                          _maxStars = values.end.toInt();
                        });
                      },
                    ),
                  ],
                ),
                SizedBox(height: 16),

                // Trier par
                DropdownButtonFormField(
                  initialValue: _selectedSort,
                  items: [
                    DropdownMenuItem(
                      value: 'relevance',
                      child: Text('Pertinence'),
                    ),
                    DropdownMenuItem(
                      value: 'price_asc',
                      child: Text('Prix croissant'),
                    ),
                    DropdownMenuItem(
                      value: 'price_desc',
                      child: Text('Prix décroissant'),
                    ),
                    DropdownMenuItem(
                      value: 'rating',
                      child: Text('Meilleures notes'),
                    ),
                    DropdownMenuItem(
                      value: 'stars',
                      child: Text('Plus d\'étoiles'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() => _selectedSort = value!);
                    _applyFilters();
                  },
                  decoration: InputDecoration(
                    labelText: 'Trier par',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                SizedBox(height: 16),

                // Appliquer les filtres
                ElevatedButton.icon(
                  onPressed: _applyFilters,
                  icon: Icon(Icons.filter_alt, size: 18),
                  label: Text('Appliquer les filtres'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                    minimumSize: Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),

          // Bouton pour afficher/masquer les filtres
          if (!_showFilters)
            TextButton.icon(
              onPressed: _toggleFilters,
              icon: Icon(Icons.filter_alt_outlined, size: 18),
              label: Text('Plus de filtres'),
              style: TextButton.styleFrom(foregroundColor: _primaryColor),
            ),
        ],
      ),
    );
  }

  Widget _buildSuggestions() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Historique de recherche
          if (_searchHistory.isNotEmpty) ...[
            Text(
              'Recherches récentes',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _searchHistory.map((query) {
                return ActionChip(
                  label: Text(query),
                  onPressed: () {
                    _searchController.text = query;
                    _performSearch(query);
                  },
                  avatar: Icon(Icons.history, size: 16),
                );
              }).toList(),
            ),
            SizedBox(height: 24),
          ],

          // Hôtels populaires
          Text(
            'Hôtels populaires',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[800],
            ),
          ),
          SizedBox(height: 12),

          if (_popularHotels.isNotEmpty)
            Column(
              children: _popularHotels.map((hotel) {
                final data = hotel.data() as Map<String, dynamic>;
                final hotelId = hotel.id;

                return _buildPopularHotelCard(hotelId, data);
              }).toList(),
            )
          else
            Center(
              child: Column(
                children: [
                  Icon(Icons.hotel, size: 60, color: Colors.grey[400]),
                  SizedBox(height: 16),
                  Text(
                    'Aucun hôtel populaire',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),

          // Suggestions de destinations
          SizedBox(height: 24),
          Text(
            'Destinations populaires',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[800],
            ),
          ),
          SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildDestinationChip('Paris', Icons.location_city),
              _buildDestinationChip('Lyon', Icons.location_city),
              _buildDestinationChip('Marseille', Icons.beach_access),
              _buildDestinationChip('Nice', Icons.beach_access),
              _buildDestinationChip('Bordeaux', Icons.wine_bar),
              _buildDestinationChip('Lille', Icons.location_city),
              _buildDestinationChip('Toulouse', Icons.location_city),
              _buildDestinationChip('Montpellier', Icons.beach_access),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _loadAllHotels() async {
    try {
      final hotels = await Databasemeethods().getAllHotels(
        limit: 100,
      ); // Fetch enough hotels
      setState(() => _allHotels = hotels);
    } catch (e) {
      print('Error loading all hotels: $e');
    }
  }

  // Méthodes utilitaires
  Future<void> _loadPopularHotels() async {
    try {
      final snapshot = await _firestore
          .collection('hotel')
          .where('isActive', isEqualTo: true)
          .orderBy('rating', descending: true)
          .limit(5)
          .get();

      setState(() => _popularHotels = snapshot.docs);
    } catch (e) {
      print('Error loading popular hotels: $e');
    }
  }

  Future<void> _loadSearchHistory() async {
    // Charger depuis SharedPreferences
    // Pour l'instant, historique simulé
    setState(() {
      _searchHistory = [
        'Paris',
        'Hôtel de luxe',
        'Piscine',
        'Spa',
        'Centre-ville',
      ];
    });
  }

  void _performSearch(String query) {
    if (query.isEmpty) {
      setState(() => _searchResults = []);
      return;
    }

    setState(() => _isLoading = true);

    // Simulate small delay for UI responsiveness feeling
    Future.delayed(Duration(milliseconds: 100), () {
      final lowerQuery = query.toLowerCase();
      final results = _allHotels.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final hotelName = data['hotelName']?.toString().toLowerCase() ?? '';
        final address = data['address']?.toString().toLowerCase() ?? '';
        final description = data['description']?.toString().toLowerCase() ?? '';

        return hotelName.contains(lowerQuery) ||
            address.contains(lowerQuery) ||
            description.contains(lowerQuery);
      }).toList();

      if (mounted) {
        setState(() {
          _searchResults = results;
          _isLoading = false;
        });
      }
    });
  }

  void _toggleFilters() {
    setState(() => _showFilters = !_showFilters);
  }

  Future<void> _viewHotelDetails(
    String hotelId,
    Map<String, dynamic> data,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Veuillez vous connecter pour voir les détails'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HotelDetailsPage(
          hotelData: data,
          hotelId: hotelId,
          userId: user.uid,
          checkInDate: _checkInDate,
          checkOutDate: _checkOutDate,
          guests: _guests,
          rooms: _rooms,
        ),
      ),
    );
  }
}
