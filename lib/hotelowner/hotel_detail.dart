import 'dart:io';

// Correction de l'import
import 'package:booking_app/hotelowner/owner_home.dart';
import 'package:booking_app/services/cloudinary_service.dart';
import 'package:booking_app/services/constant.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

class HotelDetail extends StatefulWidget {
  final Map<String, dynamic>? hotelData;
  final String? hotelId;

  const HotelDetail({super.key, this.hotelData, this.hotelId});

  @override
  State<HotelDetail> createState() => _HotelDetailState();
}

class _HotelDetailState extends State<HotelDetail> {
  // Contrôleurs de formulaire
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _addressController;
  late TextEditingController _descriptionController;
  late TextEditingController _contactController;
  late TextEditingController _emailController;
  late TextEditingController _latController;
  late TextEditingController _lngController;
  late TextEditingController _totalRoomsController;

  // Catégories d'équipements
  final Map<String, List<String>> _amenityCategories = {
    'Général': [
      'Parking gratuit',
      'WiFi gratuit',
      'Piscine',
      'Spa',
      'Salle de sport',
      'Jacuzzi',
      'Sauna',
      'Terrasse',
      'Jardin',
    ],
    'Chambres': [
      'Climatisation',
      'Chauffage',
      'Télévision',
      'Coffre-fort',
      'Minibar',
      'Bureau',
      'Fer à repasser',
      'Sèche-cheveux',
      'Produits de bain',
    ],
    'Services': [
      'Petit-déjeuner',
      'Restaurant',
      'Room service',
      'Réception 24h/24',
      'Bagagerie',
      'Navette aéroport',
      'Location de voiture',
      'Service de blanchisserie',
      'Concierge',
    ],
    'Accessibilité': [
      'Chambres adaptées',
      'Ascenseur',
      'Rampe d\'accès',
      'Toilettes adaptées',
      'Personnel formé',
    ],
    'Affaires': [
      'Salles de réunion',
      'Centre d\'affaires',
      'Équipement audiovisuel',
      'Imprimante/scanner',
      'Fax',
    ],
    'Famille': [
      'Chambres communicantes',
      'Lit bébé',
      'Chaise haute',
      'Service de babysitting',
      'Jeux pour enfants',
    ],
  };

  final Map<String, bool> _selectedAmenities = {};
  final Map<String, bool> _expandedCategories = {};

  // Autres champs
  int _selectedStars = 3;
  final List<File> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;
  bool _isEditMode = false;
  String _statusMessage = '';

  // Couleurs
  final Color _primaryColor = Color(0xFF6A11CB);
  final Color _secondaryColor = Color(0xFF2575FC);
  final Color _accentColor = Color(0xFFFF6B6B);
  final Color _successColor = Color(0xFF4CAF50);
  final Color _backgroundColor = Color(0xFFF8F9FA);
  final Color _cardColor = Colors.white;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            _buildHeader(),

            // Formulaire
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Images
                    _buildImageSection(),
                    SizedBox(height: 24),

                    // Informations de base
                    _buildSectionTitle('Informations de base', Icons.info),
                    SizedBox(height: 16),

                    _buildTextField(
                      label: 'Nom de l\'hôtel *',
                      controller: _nameController,
                      icon: Icons.business,
                      hint: 'Ex: Hôtel de Luxe Paris',
                      maxLines: 1,
                    ),
                    SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            label: 'Prix par nuit (€) *',
                            controller: _priceController,
                            icon: Icons.euro,
                            hint: 'Ex: 150',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: _buildTextField(
                            label: 'Nombre de chambres *',
                            controller: _totalRoomsController,
                            icon: Icons.king_bed,
                            hint: 'Ex: 50',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),

                    // Étoiles
                    _buildStarsSection(),
                    SizedBox(height: 24),

                    // Localisation
                    _buildSectionTitle('Localisation', Icons.location_on),
                    SizedBox(height: 16),

                    _buildTextField(
                      label: 'Adresse complète *',
                      controller: _addressController,
                      icon: Icons.place,
                      hint: 'Ex: 123 Avenue des Champs-Élysées, 75008 Paris',
                      maxLines: 2,
                    ),
                    SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            label: 'Latitude',
                            controller: _latController,
                            icon: Icons.gps_fixed,
                            hint: 'Ex: 48.8566',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: _buildTextField(
                            label: 'Longitude',
                            controller: _lngController,
                            icon: Icons.gps_fixed,
                            hint: 'Ex: 2.3522',
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 24),

                    // Contact
                    _buildSectionTitle('Contact', Icons.contact_phone),
                    SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            label: 'Téléphone *',
                            controller: _contactController,
                            icon: Icons.phone,
                            hint: 'Ex: +33 1 23 45 67 89',
                            keyboardType: TextInputType.phone,
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: _buildTextField(
                            label: 'Email',
                            controller: _emailController,
                            icon: Icons.email,
                            hint: 'Ex: contact@hotel.com',
                            keyboardType: TextInputType.emailAddress,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 24),

                    // Équipements
                    _buildSectionTitle(
                      'Équipements & Services',
                      Icons.emoji_food_beverage,
                    ),
                    SizedBox(height: 16),

                    _buildAmenitiesSection(),
                    SizedBox(height: 24),

                    // Description
                    _buildSectionTitle('Description', Icons.description),
                    SizedBox(height: 16),

                    _buildDescriptionField(),
                    SizedBox(height: 32),

                    // Bouton d'action
                    _buildActionButton(),
                    SizedBox(height: 20),

                    // Information
                    _buildInfoBox(),
                    SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _addressController.dispose();
    _descriptionController.dispose();
    _contactController.dispose();
    _emailController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _totalRoomsController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();

    _initializeControllers();
    _initializeAmenities();
    _initializeCategories();

    _isEditMode = widget.hotelData != null;
  }

  Widget _buildActionButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_primaryColor, _secondaryColor],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _primaryColor.withOpacity(0.3),
            blurRadius: 15,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submitHotelDetails,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _isLoading
            ? SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.cloud_upload, size: 22),
                  SizedBox(width: 12),
                  Text(
                    _isEditMode ? 'Mettre à jour' : 'Publier l\'hôtel',
                    style: GoogleFonts.inter(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildAmenitiesSection() {
    return Column(
      children: _amenityCategories.entries.map((entry) {
        final category = entry.key;
        final amenities = entry.value;
        final isExpanded = _expandedCategories[category] ?? false;

        return Container(
          margin: EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Column(
            children: [
              // En-tête de catégorie
              ListTile(
                leading: _getCategoryIcon(category),
                title: Text(
                  category,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                ),
                trailing: Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: Colors.grey[600],
                ),
                onTap: () {
                  setState(() {
                    _expandedCategories[category] = !isExpanded;
                  });
                },
              ),

              // Contenu de la catégorie
              if (isExpanded)
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: amenities.map((amenity) {
                      final isSelected = _selectedAmenities[amenity] ?? false;

                      return FilterChip(
                        label: Text(
                          amenity,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: isSelected ? Colors.white : Colors.grey[700],
                          ),
                        ),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            _selectedAmenities[amenity] = selected;
                          });
                        },
                        selectedColor: _primaryColor,
                        checkmarkColor: Colors.white,
                        backgroundColor: Colors.grey[100],
                        shape: StadiumBorder(
                          side: BorderSide(
                            color: isSelected
                                ? _primaryColor
                                : Colors.grey[300]!,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDescriptionField() {
    return Container(
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: TextField(
        controller: _descriptionController,
        maxLines: 6,
        decoration: InputDecoration(
          hintText:
              'Décrivez votre hôtel en détail...\n'
              '• Emplacement et accès\n'
              '• Types de chambres disponibles\n'
              '• Équipements et services\n'
              '• Points forts et particularités\n'
              '• Environnement et attractions à proximité',
          hintStyle: GoogleFonts.inter(
            fontSize: 14,
            color: Colors.grey[500],
            height: 1.5,
          ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(16),
        ),
        style: GoogleFonts.inter(fontSize: 14, height: 1.5),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_primaryColor, _secondaryColor],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEditMode ? 'Modifier l\'hôtel' : 'Ajouter un hôtel',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  _isEditMode
                      ? 'Mettez à jour les informations de votre établissement'
                      : 'Renseignez les informations de votre nouvel établissement',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
          if (_statusMessage.isNotEmpty)
            Tooltip(
              message: _statusMessage,
              child: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _statusMessage.contains('❌')
                      ? Icons.error
                      : _statusMessage.contains('✅')
                      ? Icons.check_circle
                      : Icons.info,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Photos de l\'hôtel',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            if (_selectedImages.isNotEmpty)
              TextButton.icon(
                onPressed: _selectImages,
                icon: Icon(Icons.add_photo_alternate, size: 16),
                label: Text('Ajouter'),
                style: TextButton.styleFrom(foregroundColor: _primaryColor),
              ),
          ],
        ),
        SizedBox(height: 12),

        if (_selectedImages.isEmpty)
          GestureDetector(
            onTap: _selectImages,
            child: Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.grey[300]!,
                  width: 2,
                  style: BorderStyle.solid,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.cloud_upload, size: 48, color: Colors.grey[400]),
                  SizedBox(height: 12),
                  Text(
                    'Ajouter des photos',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[600],
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Glissez ou cliquez pour ajouter des images',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: Colors.grey[500],
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'JPG, PNG - Max 10MB par image',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: Colors.grey[400],
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Column(
            children: [
              // Grille d'images
              GridView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1,
                ),
                itemCount: _selectedImages.length + 1,
                itemBuilder: (context, index) {
                  if (index == _selectedImages.length) {
                    // Bouton d'ajout
                    return GestureDetector(
                      onTap: _selectImages,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.grey[300]!,
                            style: BorderStyle.solid,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add, color: Colors.grey[500]),
                            SizedBox(height: 4),
                            Text(
                              'Ajouter',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  // Image
                  return Stack(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          image: DecorationImage(
                            image: FileImage(_selectedImages[index]),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () => _removeImage(index),
                          child: Container(
                            padding: EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.5),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.close,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              SizedBox(height: 12),

              // Recommandations
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lightbulb, size: 16, color: Colors.blue),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Ajoutez au moins 3 photos de bonne qualité. La première photo sera l\'image principale.',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.blue[800],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildInfoBox() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue[100]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info, color: Colors.blue[700]),
              SizedBox(width: 12),
              Text(
                'Informations importantes',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.blue[800],
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            '• Les champs marqués d\'un * sont obligatoires\n'
            '• Les images sont stockées de manière sécurisée sur Cloudinary\n'
            '• Toutes les données sont sauvegardées sur Firebase\n'
            '• Les coordonnées GPS sont utilisées pour le positionnement sur la carte\n'
            '• L\'hôtel sera vérifié avant publication',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.blue[700],
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: _primaryColor),
        ),
        SizedBox(width: 12),
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.grey[800],
          ),
        ),
      ],
    );
  }

  Widget _buildStarsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Classification en étoiles',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: 12),
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Column(
            children: [
              // Étoiles
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedStars = index + 1;
                      });
                    },
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: 200),
                      margin: EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        Icons.star,
                        size: 36,
                        color: index < _selectedStars
                            ? Colors.amber
                            : Colors.grey[300],
                      ),
                    ),
                  );
                }),
              ),
              SizedBox(height: 16),

              // Description des étoiles
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hôtel $_selectedStars étoiles',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _primaryColor,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      _getStarDescription(_selectedStars),
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: Colors.grey[600],
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    TextInputType? keyboardType,
    int? maxLines = 1,
    bool isRequired = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
            if (isRequired)
              Text(
                ' *',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.red,
                ),
              ),
          ],
        ),
        SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: Colors.grey[600]),
              hintText: hint,
              hintStyle: GoogleFonts.inter(color: Colors.grey[500]),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: maxLines == 1 ? 0 : 16,
              ),
            ),
            style: GoogleFonts.inter(fontSize: 15),
          ),
        ),
      ],
    );
  }

  Icon _getCategoryIcon(String category) {
    switch (category) {
      case 'Général':
        return Icon(Icons.home, color: Colors.blue);
      case 'Chambres':
        return Icon(Icons.king_bed, color: Colors.purple);
      case 'Services':
        return Icon(Icons.room_service, color: Colors.green);
      case 'Accessibilité':
        return Icon(Icons.accessible, color: Colors.orange);
      case 'Affaires':
        return Icon(Icons.business_center, color: Colors.red);
      case 'Famille':
        return Icon(Icons.family_restroom, color: Colors.pink);
      default:
        return Icon(Icons.check_circle, color: _primaryColor);
    }
  }

  String _getStarDescription(int stars) {
    switch (stars) {
      case 1:
        return 'Hôtel économique avec les services de base. Confort simple mais propre.';
      case 2:
        return 'Hôtel standard avec services supplémentaires comme la télévision et le petit-déjeuner.';
      case 3:
        return 'Hôtel confortable avec des équipements complets et un service de qualité.';
      case 4:
        return 'Hôtel haut de gamme avec des services premium et des équipements luxueux.';
      case 5:
        return 'Hôtel de luxe avec des services exceptionnels, équipements de haute qualité et personnel dédié.';
      default:
        return 'Classification standard.';
    }
  }

  void _initializeAmenities() {
    final data = widget.hotelData ?? {};
    final existingAmenities = List<String>.from(data['amenities'] ?? []);

    // Initialiser toutes les commodités
    _amenityCategories.forEach((category, amenities) {
      for (var amenity in amenities) {
        _selectedAmenities[amenity] = existingAmenities.contains(amenity);
      }
    });
  }

  void _initializeCategories() {
    // Par défaut, toutes les catégories sont réduites sauf la première
    final categories = _amenityCategories.keys.toList();
    for (var i = 0; i < categories.length; i++) {
      _expandedCategories[categories[i]] = i == 0;
    }
  }

  void _initializeControllers() {
    final data = widget.hotelData ?? {};

    _nameController = TextEditingController(text: data['hotelName'] ?? '');
    _priceController = TextEditingController(
      text: (data['nightlyRate'] ?? 0.0).toString(),
    );
    _addressController = TextEditingController(text: data['address'] ?? '');
    _descriptionController = TextEditingController(
      text: data['description'] ?? '',
    );
    _contactController = TextEditingController(
      text: data['contactNumber'] ?? '',
    );
    _emailController = TextEditingController(text: data['email'] ?? '');
    _latController = TextEditingController(
      text: (data['latitude'] ?? 36.8065).toString(),
    );
    _lngController = TextEditingController(
      text: (data['longitude'] ?? 10.1815).toString(),
    );
    _totalRoomsController = TextEditingController(
      text: (data['totalRooms'] ?? 10).toString(),
    );

    _selectedStars = data['stars'] ?? 3;
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
    _updateStatus('Image supprimée');
  }

  // Méthodes utilitaires
  Future<void> _selectImages() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (images.isNotEmpty) {
        for (var image in images) {
          final file = File(image.path);
          final sizeInMB = await file.length() / (1024 * 1024);

          if (sizeInMB > 10) {
            _showError(
              'L\'image ${image.name} est trop grande (${sizeInMB.toStringAsFixed(2)} MB). Max 10MB',
            );
            continue;
          }

          if (_selectedImages.length >= 10) {
            _showError('Maximum 10 images autorisées');
            break;
          }

          setState(() {
            _selectedImages.add(file);
          });
        }

        _updateStatus('✅ ${images.length} image(s) sélectionnée(s)');
      }
    } catch (e) {
      _updateStatus('❌ Erreur de sélection: $e');
      _showError('Erreur lors de la sélection des images');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.white),
            SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: _accentColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: Duration(seconds: 4),
      ),
    );
  }

  void _showSuccess(String message) {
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: Duration(seconds: 3),
      ),
    );
  }

  Future<void> _submitHotelDetails() async {
    // Validation
    if (!_validateForm()) return;

    _updateStatus('Début du processus d\'enregistrement...');
    setState(() => _isLoading = true);

    try {
      final hotelId = widget.hotelId ?? Uuid().v4();
      _updateStatus('ID de l\'hôtel: $hotelId');

      // Upload des images vers Cloudinary
      List<String> imageUrls = [];
      if (_selectedImages.isNotEmpty) {
        _updateStatus('☁️ Upload des images vers Cloudinary...');

        // Filtrer les fichiers valides
        List<File> validImages = [];
        for (var image in _selectedImages) {
          if (await image.exists()) {
            validImages.add(image);
          } else {
            print('⚠️ Image ignorée (introuvable): ${image.path}');
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Une image a été ignorée car introuvable'),
                  backgroundColor: Colors.orange,
                ),
              );
            }
          }
        }

        if (validImages.isEmpty) {
          throw Exception('Aucune image valide à uploader');
        }

        for (var i = 0; i < validImages.length; i++) {
          final image = validImages[i];
          _updateStatus('☁️ Upload image ${i + 1}/${validImages.length}...');

          try {
            final url = await CloudinaryService.uploadImage(
              image,
              folder: 'hotels/$hotelId',
            );

            if (url != null) {
              imageUrls.add(url);
            }
          } catch (e) {
            print('❌ Erreur upload image: $e');
            // On continue avec les autres images
          }
        }

        if (imageUrls.isEmpty) {
          throw Exception('Impossible d\'uploader les images');
        }

        _updateStatus('✅ ${imageUrls.length} image(s) uploadée(s)');
      } else if (widget.hotelData != null) {
        // Conserver les images existantes en mode édition
        final existingImages = List<String>.from(
          widget.hotelData!['images'] ?? [],
        );
        imageUrls.addAll(existingImages);
      }

      // Récupérer les équipements sélectionnés
      List<String> selectedAmenities = _selectedAmenities.entries
          .where((entry) => entry.value)
          .map((entry) => entry.key)
          .toList();

      // Préparer les données de l'hôtel
      final hotelData = {
        'hotelId': hotelId,
        'hotelName': _nameController.text.trim(),
        'nightlyRate': double.parse(_priceController.text.trim()),
        'totalRooms': int.parse(_totalRoomsController.text.trim()),
        'availableRooms': int.parse(_totalRoomsController.text.trim()),
        'address': _addressController.text.trim(),
        'description': _descriptionController.text.trim(),
        'contactNumber': _contactController.text.trim(),
        'email': _emailController.text.trim().isNotEmpty
            ? _emailController.text.trim()
            : null,
        'stars': _selectedStars,
        'latitude': _latController.text.trim().isNotEmpty
            ? double.parse(_latController.text.trim())
            : null,
        'longitude': _lngController.text.trim().isNotEmpty
            ? double.parse(_lngController.text.trim())
            : null,
        'amenities': selectedAmenities,
        'images': imageUrls,
        'imageUrl': imageUrls.isNotEmpty ? imageUrls.first : null,
        'storageProvider': 'cloudinary',
        'cloudName': cloudinaryCloudName,
        'updatedAt': DateTime.now(),
        'isActive': true,
        'rating': widget.hotelData?['rating'] ?? 0.0,
        'reviewCount': widget.hotelData?['reviewCount'] ?? 0,
        'totalBookings': widget.hotelData?['totalBookings'] ?? 0,
        'totalRevenue': widget.hotelData?['totalRevenue'] ?? 0.0,
      };

      // Ajouter l'ID du propriétaire
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        hotelData['ownerId'] = currentUser.uid;
        hotelData['ownerEmail'] = currentUser.email;
      }

      // Ajouter la date de création si nouveau
      if (!_isEditMode) {
        hotelData['createdAt'] = DateTime.now();
      }

      _updateStatus('💾 Sauvegarde des données...');

      // Sauvegarder dans Firestore
      await FirebaseFirestore.instance
          .collection('hotel')
          .doc(hotelId)
          .set(hotelData, SetOptions(merge: true));

      _showSuccess(
        _isEditMode
            ? '✅ Hôtel mis à jour avec succès!'
            : '✅ Hôtel ajouté avec succès!',
      );

      // Attendre un peu avant de naviguer
      await Future.delayed(Duration(seconds: 2));

      // Naviguer vers la page appropriée
      if (_isEditMode) {
        Navigator.pop(context, true); // Retour avec succès
      } else {
        // Navigation vers la page OwnerHome après création
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => OwnerHome()),
          (route) => false,
        );
      }
    } catch (e) {
      _updateStatus('💥 Erreur: $e');
      _showError('Erreur: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _updateStatus(String message) {
    print('🔍 Status: $message');
    setState(() => _statusMessage = message);
  }

  bool _validateForm() {
    if (_nameController.text.trim().isEmpty) {
      _showError('Veuillez entrer le nom de l\'hôtel');
      return false;
    }

    final price = double.tryParse(_priceController.text.trim());
    if (price == null || price <= 0) {
      _showError('Veuillez entrer un prix valide');
      return false;
    }

    final rooms = int.tryParse(_totalRoomsController.text.trim());
    if (rooms == null || rooms <= 0) {
      _showError('Veuillez entrer un nombre de chambres valide');
      return false;
    }

    if (_addressController.text.trim().isEmpty) {
      _showError('Veuillez entrer l\'adresse de l\'hôtel');
      return false;
    }

    if (_contactController.text.trim().isEmpty) {
      _showError('Veuillez entrer un numéro de contact');
      return false;
    }

    if (_selectedImages.isEmpty && !_isEditMode) {
      _showError('Veuillez ajouter au moins une photo de l\'hôtel');
      return false;
    }

    return true;
  }
}
