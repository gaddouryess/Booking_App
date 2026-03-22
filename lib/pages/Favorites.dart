import 'package:booking_app/pages/detail_page.dart';
import 'package:booking_app/services/database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FavoritesPage extends StatefulWidget {
  final String userId;

  const FavoritesPage({super.key, required this.userId});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  final Databasemeethods _database = Databasemeethods();

  String _searchQuery = '';
  String _sortBy = 'recent'; // recent, price_asc, price_desc, rating

  // Couleurs
  final Color _primaryColor = Color(0xFF6A11CB);
  final Color _secondaryColor = Color(0xFF2575FC);
  final Color _accentColor = Color(0xFFFF6B6B);
  final Color _backgroundColor = Color(0xFFF8F9FA);
  final Color _cardColor = Colors.white;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // Filtres et recherche
          _buildFilterSection(),

          // Liste des favoris
          Expanded(
            child: StreamBuilder<List<DocumentSnapshot>>(
              stream: _database.getUserFavoritesStream(widget.userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildLoadingState();
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Erreur: ${snapshot.error}'));
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return _buildEmptyState();
                }

                // Filtrage et Tri
                List<DocumentSnapshot> filteredFavorites = List.from(
                  snapshot.data!,
                );

                // Filtrer
                if (_searchQuery.isNotEmpty) {
                  filteredFavorites = filteredFavorites.where((hotel) {
                    final data = hotel.data() as Map<String, dynamic>;
                    final hotelName =
                        data['hotelName']?.toString().toLowerCase() ?? '';
                    final address =
                        data['address']?.toString().toLowerCase() ?? '';
                    return hotelName.contains(_searchQuery) ||
                        address.contains(_searchQuery);
                  }).toList();
                }

                // Trier
                filteredFavorites.sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;

                  switch (_sortBy) {
                    case 'price_asc':
                      return (aData['nightlyRate'] ?? 0.0).compareTo(
                        bData['nightlyRate'] ?? 0.0,
                      );
                    case 'price_desc':
                      return (bData['nightlyRate'] ?? 0.0).compareTo(
                        aData['nightlyRate'] ?? 0.0,
                      );
                    case 'rating':
                      return (bData['rating'] ?? 0.0).compareTo(
                        aData['rating'] ?? 0.0,
                      );
                    default: // recent
                      final aAdded = aData['addedAt'] as Timestamp?;
                      final bAdded = bData['addedAt'] as Timestamp?;
                      return (bAdded ?? Timestamp.now()).compareTo(
                        aAdded ?? Timestamp.now(),
                      );
                  }
                });

                if (filteredFavorites.isEmpty && _searchQuery.isNotEmpty) {
                  return Center(
                    child: Text("Aucun résultat pour votre recherche"),
                  );
                }

                return ListView.builder(
                  padding: EdgeInsets.all(16),
                  itemCount: filteredFavorites.length,
                  itemBuilder: (context, index) {
                    final hotel = filteredFavorites[index];
                    final data = hotel.data() as Map<String, dynamic>;
                    final hotelId = hotel.id;
                    return _buildFavoriteCard(hotelId, data);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: Text(
        'Mes Favoris',
        style: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      backgroundColor: _primaryColor,
      elevation: 0,
      actions: [
        PopupMenuButton(
          icon: Icon(Icons.sort, color: Colors.white),
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'recent',
              child: Row(
                children: [
                  Icon(Icons.access_time, color: _primaryColor),
                  SizedBox(width: 8),
                  Text('Plus récents'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'price_asc',
              child: Row(
                children: [
                  Icon(Icons.arrow_upward, color: Colors.green),
                  SizedBox(width: 8),
                  Text('Prix croissant'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'price_desc',
              child: Row(
                children: [
                  Icon(Icons.arrow_downward, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Prix décroissant'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'rating',
              child: Row(
                children: [
                  Icon(Icons.star, color: Colors.amber),
                  SizedBox(width: 8),
                  Text('Meilleures notes'),
                ],
              ),
            ),
          ],
          onSelected: (value) => _sortFavorites(value),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border, size: 100, color: Colors.grey[300]),
          SizedBox(height: 24),
          Text(
            'Aucun favori',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          SizedBox(height: 12),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 48),
            child: Text(
              'Ajoutez des hôtels à vos favoris en cliquant sur l\'icône cœur sur les cartes d\'hôtel.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 15,
                color: Colors.grey[600],
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFavoriteCard(String hotelId, Map<String, dynamic> data) {
    final hotelName = data['hotelName'] ?? 'Hôtel sans nom';
    final price = (data['nightlyRate'] ?? 0.0).toDouble();
    final address = data['address'] ?? 'Adresse non spécifiée';
    final imageUrl = data['imageUrl'] ?? '';
    final stars = data['stars'] ?? 1;

    return Container(
      margin: EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _viewHotelDetails(hotelId, data),
          borderRadius: BorderRadius.circular(16),
          child: Row(
            children: [
              // Image (Compacte)
              ClipRRect(
                borderRadius: BorderRadius.horizontal(
                  left: Radius.circular(16),
                ),
                child: SizedBox(
                  width: 120,
                  height: 120,
                  child: imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                color: Colors.grey[200],
                                child: Icon(Icons.error),
                              ),
                        )
                      : Container(
                          color: Colors.grey[100],
                          child: Icon(Icons.hotel, color: Colors.grey[400]),
                        ),
                ),
              ),

              // Contenu
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Titre et Étoiles
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              hotelName,
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[800],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(Icons.star, size: 14, color: Colors.amber),
                              Text(
                                '$stars',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      SizedBox(height: 4),

                      // Adresse
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 12,
                            color: Colors.grey[500],
                          ),
                          SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              address,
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
                      SizedBox(height: 8),

                      // Prix et Actions
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${price.toStringAsFixed(0)}€',
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: _primaryColor,
                                ),
                              ),
                              Text(
                                '/nuit',
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: Icon(Icons.favorite, color: _accentColor),
                            onPressed: () => _removeFromFavorites(hotelId),
                            padding: EdgeInsets.zero,
                            constraints: BoxConstraints(),
                            iconSize: 24,
                            splashRadius: 24,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterSection() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        onChanged: (value) {
          setState(() => _searchQuery = value.toLowerCase());
        },
        decoration: InputDecoration(
          hintText: 'Rechercher dans les favoris...',
          prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear),
                  onPressed: () {
                    setState(() => _searchQuery = '');
                    FocusScope.of(context).unfocus();
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.grey[50],
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 16),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(child: CircularProgressIndicator(color: _primaryColor));
  }

  Future<void> _removeFromFavorites(String hotelId) async {
    try {
      await _database.removeFromFavorites(widget.userId, hotelId);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Retiré des favoris'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _sortFavorites(String sortBy) {
    setState(() => _sortBy = sortBy);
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
          userId: widget.userId,
        ),
      ),
    );
  }
}
