import 'dart:async';

import 'package:booking_app/services/database.dart';
import 'package:booking_app/services/responsive_utils.dart';
import 'package:booking_app/services/stripe_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class HotelDetailsPage extends StatefulWidget {
  final Map<String, dynamic> hotelData;
  final String hotelId;
  final String userId;
  final DateTime? checkInDate;
  final DateTime? checkOutDate;
  final int? guests;
  final int? rooms;

  const HotelDetailsPage({
    super.key,
    required this.hotelData,
    required this.hotelId,
    required this.userId,
    this.checkInDate,
    this.checkOutDate,
    this.guests,
    this.rooms,
  });

  @override
  State<HotelDetailsPage> createState() => _HotelDetailsPageState();
}

class _HotelDetailsPageState extends State<HotelDetailsPage> {
  // Variables pour la réservation
  late DateTime _checkInDate;
  late DateTime _checkOutDate;
  late int _numberOfGuests;
  late int _numberOfRooms;
  int _numberOfNights = 3;

  // Variables d'état
  bool _isLoading = false;
  bool _isFavorite = false;

  // Couleurs du thème
  final Color _primaryColor = Color(0xFF6A11CB);
  final Color _secondaryColor = Color(0xFF2575FC);
  final Color _accentColor = Color(0xFFFF6B6B);
  final Color _backgroundColor = Color(0xFFF8F9FA);
  final Color _textColor = Color(0xFF333333);
  final Color _successColor = Color(0xFF4CAF50);

  @override
  Widget build(BuildContext context) {
    String hotelName = widget.hotelData['hotelName'] ?? 'Hôtel sans nom';
    String address = widget.hotelData['address'] ?? 'Adresse non spécifiée';
    String description =
        widget.hotelData['description'] ?? 'Aucune description disponible';
    String imageUrl = widget.hotelData['imageUrl'] ?? '';
    double pricePerNight =
        double.tryParse(widget.hotelData['nightlyRate']?.toString() ?? '0') ??
        0.0;

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            floating: false,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  imageUrl.isNotEmpty
                      ? Image.network(imageUrl, fit: BoxFit.cover)
                      : Container(
                          color: _primaryColor.withValues(alpha: 0.1),
                          child: Center(
                            child: Icon(
                              Icons.hotel,
                              size: 80,
                              color: _primaryColor,
                            ),
                          ),
                        ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.6),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 20,
                    left: 20,
                    right: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hotelName,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            shadows: [
                              Shadow(blurRadius: 10, color: Colors.black),
                            ],
                          ),
                        ),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on,
                              color: Colors.white,
                              size: 16,
                            ),
                            SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                address,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  shadows: [
                                    Shadow(blurRadius: 5, color: Colors.black),
                                  ],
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
            actions: [
              IconButton(
                onPressed: _toggleFavorite,
                icon: Icon(
                  _isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: _isFavorite ? Colors.red : Colors.white,
                ),
              ),
            ],
          ),
          SliverList(
            delegate: SliverChildListDelegate([
              Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Note et prix
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildStarsRating(),
                        Text(
                          '${pricePerNight.toStringAsFixed(2)} €/nuit',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: _primaryColor,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20),

                    // Boutons d'action
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _showContactOptions,
                            icon: Icon(Icons.phone, size: 20),
                            label: Text('Contacter'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _successColor,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _selectDate(context, true),
                            icon: Icon(Icons.calendar_today, size: 20),
                            label: Text('Dates'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _primaryColor,
                              side: BorderSide(color: _primaryColor),
                              padding: EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 30),

                    // Carte
                    Text(
                      'Localisation',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: _textColor,
                      ),
                    ),
                    SizedBox(height: 10),
                    _mapSection(),
                    SizedBox(height: 30),

                    // Services et équipements
                    Text(
                      'Services et équipements',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: _textColor,
                      ),
                    ),
                    SizedBox(height: 15),
                    _buildAmenitiesGrid(),
                    SizedBox(height: 30),

                    // Description
                    Text(
                      'Description',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: _textColor,
                      ),
                    ),
                    SizedBox(height: 10),
                    Container(
                      padding: EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 5,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        description,
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey[700],
                          height: 1.5,
                        ),
                      ),
                    ),
                    SizedBox(height: 30),

                    // Configuration de la réservation
                    Text(
                      'Configuration de réservation',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: _textColor,
                      ),
                    ),
                    SizedBox(height: 15),

                    // Dates
                    Container(
                      padding: EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Arrivée',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    SizedBox(height: 5),
                                    GestureDetector(
                                      onTap: () => _selectDate(context, true),
                                      child: Container(
                                        padding: EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: Colors.grey.shade300,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              DateFormat(
                                                'dd/MM/yyyy',
                                              ).format(_checkInDate),
                                              style: TextStyle(fontSize: 16),
                                            ),
                                            Icon(
                                              Icons.calendar_today,
                                              color: _primaryColor,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Départ',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    SizedBox(height: 5),
                                    GestureDetector(
                                      onTap: () => _selectDate(context, false),
                                      child: Container(
                                        padding: EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: Colors.grey.shade300,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              DateFormat(
                                                'dd/MM/yyyy',
                                              ).format(_checkOutDate),
                                              style: TextStyle(fontSize: 16),
                                            ),
                                            Icon(
                                              Icons.calendar_today,
                                              color: _primaryColor,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 15),
                          Text(
                            '$_numberOfNights nuit${_numberOfNights > 1 ? 's' : ''}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 30),

                    // Nombre de chambres et personnes
                    Container(
                      padding: EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Chambres',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: _textColor,
                                  ),
                                ),
                                SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    IconButton(
                                      onPressed: () {
                                        if (_numberOfRooms > 1) {
                                          setState(() {
                                            _numberOfRooms--;
                                            if (_numberOfGuests >
                                                _numberOfRooms * 2) {
                                              _numberOfGuests =
                                                  _numberOfRooms * 2;
                                            }
                                          });
                                        }
                                      },
                                      icon: Icon(
                                        Icons.remove_circle,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      '$_numberOfRooms',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () {
                                        setState(() => _numberOfRooms++);
                                      },
                                      icon: Icon(
                                        Icons.add_circle,
                                        color: _primaryColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            height: 60,
                            width: 1,
                            color: Colors.grey[300],
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Personnes',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: _textColor,
                                  ),
                                ),
                                SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    IconButton(
                                      onPressed: () {
                                        if (_numberOfGuests > 1) {
                                          setState(() => _numberOfGuests--);
                                        }
                                      },
                                      icon: Icon(
                                        Icons.remove_circle,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      '$_numberOfGuests',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () {
                                        if (_numberOfGuests <
                                            _numberOfRooms * 2) {
                                          setState(() => _numberOfGuests++);
                                        } else {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Maximum 2 personnes par chambre',
                                              ),
                                              backgroundColor: Colors.orange,
                                              duration: Duration(seconds: 2),
                                            ),
                                          );
                                        }
                                      },
                                      icon: Icon(
                                        Icons.add_circle,
                                        color:
                                            _numberOfGuests < _numberOfRooms * 2
                                            ? _primaryColor
                                            : Colors.grey,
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
                    SizedBox(height: 30),

                    // Résumé et paiement
                    _buildBookingSummary(),
                    SizedBox(height: 30),
                  ],
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();

    // Initialiser les dates avec les valeurs par défaut ou celles passées
    _checkInDate = widget.checkInDate ?? DateTime.now();
    _checkOutDate =
        widget.checkOutDate ?? DateTime.now().add(Duration(days: 3));
    _numberOfGuests = widget.guests ?? 1;
    _numberOfRooms = widget.rooms ?? 1;

    // Calculer le nombre de nuits
    _numberOfNights = _checkOutDate.difference(_checkInDate).inDays;
    if (_numberOfNights <= 0) _numberOfNights = 1;

    _checkFavoriteStatus();
  }

  Future<void> _bookWithoutPayment() async {
    setState(() => _isLoading = true);

    try {
      double totalPrice = _calculateTotalPrice();
      await _saveBooking(false, totalPrice);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Réservation confirmée! Paiement à la réception.'),
          backgroundColor: Colors.orange,
        ),
      );

      await Future.delayed(Duration(seconds: 2));
      Navigator.pop(context, true);
    } catch (e) {
      print('Error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la réservation: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildAmenitiesGrid() {
    List<dynamic> amenities = widget.hotelData['amenities'] ?? [];

    if (amenities.isEmpty) {
      return Center(
        child: Text(
          'Aucun service disponible',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return SizedBox(
      height: 110,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: amenities.length,
        itemBuilder: (context, index) {
          final amenity = amenities[index];
          IconData icon = _getAmenityIcon(amenity.toString());
          Color color = _getAmenityColor(amenity.toString());

          return Container(
            width: 100,
            margin: EdgeInsets.only(right: 12, bottom: 4),
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: color.withOpacity(0.3)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 24, color: color),
                SizedBox(height: 8),
                Text(
                  amenity.toString(),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: _textColor,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBookingSummary() {
    double pricePerNight =
        double.tryParse(widget.hotelData['nightlyRate']?.toString() ?? '0') ??
        0.0;
    double totalPrice = _calculateTotalPrice();

    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'Résumé de réservation',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: _textColor,
            ),
          ),
          SizedBox(height: 15),
          _buildSummaryRow(
            'Prix par nuit:',
            '${pricePerNight.toStringAsFixed(2)} €',
          ),
          _buildSummaryRow('Nombre de nuits:', '$_numberOfNights nuits'),
          _buildSummaryRow('Nombre de chambres:', '$_numberOfRooms'),
          _buildSummaryRow('Nombre de personnes:', '$_numberOfGuests'),
          Divider(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total:',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _textColor,
                ),
              ),
              Text(
                '${totalPrice.toStringAsFixed(2)} €',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: _primaryColor,
                ),
              ),
            ],
          ),
          SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : () => _makePayment(),
                  icon: Icon(Icons.payment, size: 20),
                  label: Text(
                    'Payer maintenant',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isLoading ? null : () => _bookWithoutPayment(),
                  icon: Icon(Icons.calendar_today, size: 20),
                  label: Text('Réserver seulement'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _primaryColor,
                    side: BorderSide(color: _primaryColor),
                    padding: EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_isLoading)
            Padding(
              padding: EdgeInsets.only(top: 15),
              child: CircularProgressIndicator(color: _primaryColor),
            ),
        ],
      ),
    );
  }

  Widget _buildStarsRating() {
    dynamic starsValue =
        widget.hotelData['stars'] ?? widget.hotelData['rating'] ?? 5;
    int stars = 5;
    if (starsValue is num) {
      stars = starsValue.toInt();
    } else if (starsValue is String) {
      stars = int.tryParse(starsValue) ?? 5;
    }

    double rating = 0.0;
    dynamic ratingValue = widget.hotelData['rating'];
    if (ratingValue is num) {
      rating = ratingValue.toDouble();
    } else if (ratingValue is String) {
      rating = double.tryParse(ratingValue) ?? 0.0;
    }

    int reviewCount = 0;
    dynamic reviewValue = widget.hotelData['reviewCount'];
    if (reviewValue is num) {
      reviewCount = reviewValue.toInt();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            RatingBar.builder(
              initialRating: stars.toDouble(),
              minRating: 1,
              direction: Axis.horizontal,
              allowHalfRating: false,
              itemCount: 5,
              itemSize: 24,
              ignoreGestures: true,
              itemBuilder: (context, _) =>
                  Icon(Icons.star, color: Colors.amber),
              onRatingUpdate: (rating) {},
            ),
            SizedBox(width: 10),
            Text(
              '$stars Étoiles',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.amber[800],
              ),
            ),
          ],
        ),
        if (reviewCount > 0)
          Padding(
            padding: EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.star, size: 14, color: Colors.amber),
                      SizedBox(width: 4),
                      Text(
                        rating.toStringAsFixed(1),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber[800],
                        ),
                      ),
                      SizedBox(width: 4),
                      Text(
                        '($reviewCount avis)',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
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

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.w500, color: _textColor),
          ),
        ],
      ),
    );
  }

  double _calculateTotalPrice() {
    double pricePerNight =
        double.tryParse(widget.hotelData['nightlyRate']?.toString() ?? '0') ??
        0.0;
    return pricePerNight * _numberOfNights * _numberOfRooms;
  }

  Future<void> _checkFavoriteStatus() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('favorites')
          .doc(widget.hotelId)
          .get();

      setState(() {
        _isFavorite = snapshot.exists;
      });
    } catch (e) {
      print('Erreur vérification favori: $e');
    }
  }

  Color _getAmenityColor(String amenity) {
    switch (amenity.toLowerCase()) {
      case 'swimming pool':
      case 'piscine':
        return Colors.blue;
      case '4k television':
      case 'télévision':
        return Colors.purple;
      case 'night club':
        return Colors.red;
      case 'wifi free':
      case 'wifi gratuit':
        return Colors.green;
      case 'parking':
      case 'parking gratuit':
        return Colors.orange;
      case 'spa':
        return Colors.pink;
      case 'fitness gym':
      case 'salle de sport':
        return Colors.deepOrange;
      case 'restaurant':
        return Colors.brown;
      case 'room service':
      case 'service en chambre':
        return Colors.cyan;
      case 'air conditioner':
      case 'climatisation':
        return Colors.blue.shade300;
      default:
        return Colors.grey;
    }
  }

  IconData _getAmenityIcon(String amenity) {
    switch (amenity.toLowerCase()) {
      case 'swimming pool':
      case 'piscine':
        return Icons.pool;
      case '4k television':
      case 'télévision':
        return Icons.tv;
      case 'night club':
        return Icons.nightlife;
      case 'wifi free':
      case 'wifi gratuit':
        return Icons.wifi;
      case 'parking':
      case 'parking gratuit':
        return Icons.local_parking;
      case 'spa':
        return Icons.spa;
      case 'fitness gym':
      case 'salle de sport':
        return Icons.fitness_center;
      case 'restaurant':
        return Icons.restaurant;
      case 'room service':
      case 'service en chambre':
        return Icons.room_service;
      case 'air conditioner':
      case 'climatisation':
        return Icons.ac_unit;
      default:
        return Icons.check_circle;
    }
  }

  Future<void> _makePayment() async {
    setState(() => _isLoading = true);
    try {
      double totalPrice = _calculateTotalPrice();
      bool paymentSuccess = await StripeService().makePayment(
        totalPrice.toStringAsFixed(2),
        'EUR',
      );

      if (paymentSuccess) {
        await _saveBooking(true, totalPrice); // true = isPaid
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Paiement réussi ! Réservation confirmée.'),
            backgroundColor: Colors.green,
          ),
        );
        await Future.delayed(Duration(seconds: 2));
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Le paiement a échoué ou a été annulé.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Error making payment: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Remplacé: section carte Google Maps par un bouton
  Widget _mapSection() {
    String address = widget.hotelData['address'] ?? 'Monastir, Tunisia';
    String hotelName =
        widget.hotelData['hotelName'] ?? widget.hotelData['name'] ?? 'Hôtel';
    String encodedQuery = Uri.encodeComponent('$hotelName $address');

    return Container(
      margin: EdgeInsets.all(ResponsiveUtils.getResponsiveSpacing(context, 16)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_primaryColor, _secondaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(
          ResponsiveUtils.getResponsiveBorderRadius(context, desktop: 24),
        ),
        boxShadow: [
          BoxShadow(
            color: _primaryColor.withOpacity(0.3),
            blurRadius: 15,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            final url =
                'https://www.google.com/maps/search/?api=1&query=$encodedQuery';
            try {
              if (await canLaunchUrl(Uri.parse(url))) {
                await launchUrl(
                  Uri.parse(url),
                  mode: LaunchMode.externalApplication,
                );
              } else {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Impossible d\'ouvrir Google Maps'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Erreur: ${e.toString()}'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }
          },
          borderRadius: BorderRadius.circular(
            ResponsiveUtils.getResponsiveBorderRadius(context, desktop: 24),
          ),
          child: Padding(
            padding: ResponsiveUtils.getResponsivePadding(
              context,
              mobile: 20,
              tablet: 24,
              desktop: 28,
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(
                    ResponsiveUtils.getResponsiveSpacing(context, 12),
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.map,
                    color: Colors.white,
                    size: ResponsiveUtils.getResponsiveIconSize(context, 32),
                  ),
                ),
                SizedBox(
                  width: ResponsiveUtils.getResponsiveSpacing(context, 16),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Voir sur Google Maps',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: ResponsiveUtils.getResponsiveFontSize(
                            context,
                            18,
                          ),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        address,
                        style: GoogleFonts.inter(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: ResponsiveUtils.getResponsiveFontSize(
                            context,
                            14,
                          ),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white,
                  size: ResponsiveUtils.getResponsiveIconSize(context, 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveBooking(bool isPaid, double totalPrice) async {
    try {
      String bookingId = DateTime.now().millisecondsSinceEpoch.toString();
      String formattedCheckIn = DateFormat('yyyy-MM-dd').format(_checkInDate);
      String formattedCheckOut = DateFormat('yyyy-MM-dd').format(_checkOutDate);

      Map<String, dynamic> bookingData = {
        'bookingId': bookingId,
        'hotelId': widget.hotelId,
        'hotelName': widget.hotelData['hotelName'],
        'userId': widget.userId,
        'userName': FirebaseAuth.instance.currentUser?.displayName ?? 'Client',
        'userEmail': FirebaseAuth.instance.currentUser?.email ?? '',
        'userPhone': '',
        'checkInDate': formattedCheckIn,
        'checkOutDate': formattedCheckOut,
        'numberOfNights': _numberOfNights,
        'numberOfGuests': _numberOfGuests,
        'numberOfRooms': _numberOfRooms,
        'totalPrice': totalPrice,
        'isPaid': isPaid,
        'paymentMethod': isPaid ? 'stripe' : 'on_site',
        'paymentStatus': isPaid ? 'paid' : 'pending',
        'bookingStatus': 'confirmed',
        'createdAt': FieldValue.serverTimestamp(),
        'hotelAddress': widget.hotelData['address'],
        'hotelContact': widget.hotelData['contactNumber'] ?? '',
        'hotelEmail': widget.hotelData['email'] ?? '',
        'hotelStars': widget.hotelData['stars'],
        'hotelAmenities': widget.hotelData['amenities'] ?? [],
        'hotelLatitude': widget.hotelData['latitude'] ?? 0.0,
        'hotelLongitude': widget.hotelData['longitude'] ?? 0.0,
        'hotelImage': widget.hotelData['imageUrl'] ?? '',
      };

      // Sauvegarder dans la collection utilisateur
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('bookings')
          .doc(bookingId)
          .set(bookingData);

      // Sauvegarder dans la collection hôtel
      await FirebaseFirestore.instance
          .collection('hotel')
          .doc(widget.hotelId)
          .collection('bookings')
          .doc(bookingId)
          .set(bookingData);

      print('Booking saved successfully!');
    } catch (e) {
      print('Error saving booking: $e');
      rethrow;
    }
  }

  Future<void> _selectDate(BuildContext context, bool isCheckIn) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isCheckIn ? _checkInDate : _checkOutDate,
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: _primaryColor,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isCheckIn) {
          _checkInDate = picked;
          if (_checkOutDate.isBefore(picked) ||
              _checkOutDate.isAtSameMomentAs(picked)) {
            _checkOutDate = picked.add(Duration(days: 1));
          }
        } else {
          if (picked.isAfter(_checkInDate)) {
            _checkOutDate = picked;
          }
        }

        // Recalculer les nuits
        _numberOfNights = _checkOutDate.difference(_checkInDate).inDays;
        if (_numberOfNights <= 0) _numberOfNights = 1;
      });
    }
  }

  Future<void> _showContactOptions() async {
    String phone = widget.hotelData['contactNumber'] ?? '';
    String email = widget.hotelData['email'] ?? '';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              SizedBox(height: 20),
              Text(
                'Contacter l\'hôtel',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _textColor,
                ),
              ),
              SizedBox(height: 20),
              if (phone.isNotEmpty)
                ListTile(
                  leading: Container(
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _successColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.phone, color: _successColor),
                  ),
                  title: Text('Appeler'),
                  subtitle: Text(phone),
                  onTap: () async {
                    Navigator.pop(context);
                    final url = 'tel:$phone';
                    if (await canLaunch(url)) {
                      await launch(url);
                    }
                  },
                ),
              if (email.isNotEmpty)
                ListTile(
                  leading: Container(
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.email, color: _primaryColor),
                  ),
                  title: Text('Envoyer un email'),
                  subtitle: Text(email),
                  onTap: () async {
                    Navigator.pop(context);
                    final url = 'mailto:$email';
                    if (await canLaunch(url)) {
                      await launch(url);
                    }
                  },
                ),
              ListTile(
                leading: Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _secondaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.directions, color: _secondaryColor),
                ),
                title: Text('Itinéraire'),
                subtitle: Text('Ouvrir dans Google Maps'),
                onTap: () async {
                  Navigator.pop(context);
                  String address = widget.hotelData['address'] ?? '';
                  String hotelName =
                      widget.hotelData['hotelName'] ??
                      widget.hotelData['name'] ??
                      'Hôtel';
                  String query = address.isNotEmpty
                      ? '$hotelName $address'
                      : hotelName;
                  if (widget.hotelData['latitude'] != null &&
                      widget.hotelData['longitude'] != null) {
                    query =
                        '${widget.hotelData['latitude']},${widget.hotelData['longitude']}';
                  }

                  final url =
                      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}';

                  if (await canLaunchUrl(Uri.parse(url))) {
                    await launchUrl(
                      Uri.parse(url),
                      mode: LaunchMode.externalApplication,
                    );
                  }
                },
              ),
              SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Fermer'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _toggleFavorite() async {
    try {
      final database = Databasemeethods();
      if (_isFavorite) {
        await database.removeFromFavorites(widget.userId, widget.hotelId);
      } else {
        await database.addToFavorites(
          widget.userId,
          widget.hotelId,
          widget.hotelData,
        );
      }

      setState(() {
        _isFavorite = !_isFavorite;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isFavorite ? 'Ajouté aux favoris!' : 'Retiré des favoris',
          ),
          backgroundColor: _isFavorite ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      print('Erreur gestion favori: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    }
  }
}
