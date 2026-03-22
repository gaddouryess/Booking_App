import 'package:booking_app/pages/detail_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class BookingPage extends StatefulWidget {
  const BookingPage({super.key});

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  User? _user;
  bool _isLoading = true;
  List<DocumentSnapshot> _bookings = [];
  String _selectedFilter = 'all'; // 'all', 'upcoming', 'past', 'cancelled'

  // Couleurs
  final Color _primaryColor = Color(0xFF6A11CB);
  final Color _secondaryColor = Color(0xFF2575FC);
  final Color _accentColor = Color(0xFFFF6B6B);

  @override
  Widget build(BuildContext context) {
    final filteredBookings = _getFilteredBookings();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text('Mes Réservations'),
        backgroundColor: _primaryColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadUserBookings,
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: Column(
        children: [
          _buildStatsCard(),
          _buildFilterChips(),
          Expanded(
            child: _isLoading
                ? _buildLoadingState()
                : filteredBookings.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
                    onRefresh: _loadUserBookings,
                    child: ListView.builder(
                      padding: EdgeInsets.only(bottom: 20),
                      itemCount: filteredBookings.length,
                      itemBuilder: (context, index) {
                        return _buildBookingCard(filteredBookings[index]);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _getCurrentUser();
    _loadUserBookings();
  }

  Widget _buildBookingCard(DocumentSnapshot booking) {
    final data = booking.data() as Map<String, dynamic>;
    final bookingId = booking.id;
    final hotelName = data['hotelName'] ?? 'Hôtel inconnu';
    final hotelImage = data['hotelImage'] ?? '';
    final checkIn = data['checkInDate'] ?? '';
    final checkOut = data['checkOutDate'] ?? '';
    final totalPrice = (data['totalPrice'] ?? 0).toDouble();
    final isPaid = data['isPaid'] ?? false;
    final paymentStatus = data['paymentStatus'] ?? 'pending';
    final bookingStatus = data['bookingStatus'] ?? 'confirmed';
    final numberOfNights = data['numberOfNights'] ?? 0;
    final numberOfGuests = data['numberOfGuests'] ?? 1;
    final numberOfRooms = data['numberOfRooms'] ?? 1;

    final now = DateTime.now();
    final checkInDate = DateTime.tryParse(checkIn);
    final checkOutDate = DateTime.tryParse(checkOut);

    Color statusColor = Colors.green;
    String statusText = 'Confirmée';

    if (bookingStatus == 'cancelled') {
      statusColor = Colors.red;
      statusText = 'Annulée';
    } else if (checkInDate != null && checkInDate.isAfter(now)) {
      statusColor = Colors.blue;
      statusText = 'À venir';
    } else if (checkOutDate != null && checkOutDate.isBefore(now)) {
      statusColor = Colors.grey;
      statusText = 'Terminée';
    }

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Column(
        children: [
          ListTile(
            leading: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: Colors.grey[200],
              ),
              child: hotelImage.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        hotelImage,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Icon(Icons.hotel, color: Colors.grey[400]);
                        },
                      ),
                    )
                  : Icon(Icons.hotel, color: Colors.grey[400]),
            ),
            title: Text(
              hotelName,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 4),
                Text('$checkIn - $checkOut'),
                Text('$numberOfNights nuit(s) • $numberOfGuests personne(s)'),
              ],
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 10,
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '${totalPrice.toStringAsFixed(2)} €',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green[700],
                  ),
                ),
              ],
            ),
            onTap: () => _viewBookingDetails(bookingId, data),
          ),
          Divider(height: 0),
          Container(
            padding: EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Paiement: ${isPaid ? 'Payé' : 'Non payé'}',
                      style: TextStyle(
                        fontSize: 12,
                        color: isPaid ? Colors.green : Colors.orange,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '$numberOfRooms chambre(s)',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
                Row(
                  children: [
                    if (bookingStatus == 'confirmed' &&
                        checkInDate != null &&
                        checkInDate.isAfter(now))
                      TextButton(
                        onPressed: () => _cancelBooking(bookingId, hotelName),
                        child: Text(
                          'Annuler',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    IconButton(
                      onPressed: () => _viewBookingDetails(bookingId, data),
                      icon: Icon(Icons.more_vert, size: 20),
                      tooltip: 'Plus de détails',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label ',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          Expanded(child: Text(value, style: TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bookmark_border, size: 80, color: Colors.grey[400]),
          SizedBox(height: 20),
          Text(
            'Aucune réservation',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          SizedBox(height: 10),
          Text(
            'Vous n\'avez pas encore de réservations',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
          SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.explore),
            label: Text('Explorer les hôtels'),
            style: ElevatedButton.styleFrom(backgroundColor: _primaryColor),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final filters = [
      {'label': 'Toutes', 'value': 'all'},
      {'label': 'À venir', 'value': 'upcoming'},
      {'label': 'Passées', 'value': 'past'},
      {'label': 'Annulées', 'value': 'cancelled'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: filters.map((filter) {
          final isSelected = _selectedFilter == filter['value'];
          return Padding(
            padding: EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(filter['label']!),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedFilter = filter['value']!;
                });
              },
              selectedColor: _primaryColor,
              checkmarkColor: Colors.white,
              backgroundColor: Colors.grey[200],
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.grey[700],
              ),
            ),
          );
        }).toList(),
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
            'Chargement des réservations...',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 24, color: Colors.white),
        ),
        SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.8)),
        ),
      ],
    );
  }

  Widget _buildStatsCard() {
    final now = DateTime.now();
    int upcoming = 0;
    int past = 0;
    int cancelled = 0;
    double totalSpent = 0.0;

    for (var booking in _bookings) {
      final data = booking.data() as Map<String, dynamic>;
      final checkInDateStr = data['checkInDate'] ?? '';
      final checkOutDateStr = data['checkOutDate'] ?? '';
      final bookingStatus = data['bookingStatus'] ?? 'confirmed';
      final totalPrice = (data['totalPrice'] ?? 0).toDouble();
      final checkInDate = DateTime.tryParse(checkInDateStr);
      final checkOutDate = DateTime.tryParse(checkOutDateStr);

      if (bookingStatus == 'cancelled') {
        cancelled++;
      } else if (checkInDate != null && checkInDate.isAfter(now)) {
        upcoming++;
        totalSpent += totalPrice;
      } else if (checkOutDate != null && checkOutDate.isBefore(now)) {
        past++;
        totalSpent += totalPrice;
      } else {
        totalSpent += totalPrice;
      }
    }

    return Container(
      margin: EdgeInsets.all(16),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_primaryColor, _secondaryColor],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(Icons.bookmark, '$upcoming', 'À venir'),
          _buildStatItem(Icons.check_circle, '$past', 'Passées'),
          _buildStatItem(Icons.cancel, '$cancelled', 'Annulées'),
          _buildStatItem(
            Icons.monetization_on,
            '${totalSpent.toStringAsFixed(2)} €',
            'Total',
          ),
        ],
      ),
    );
  }

  Future<void> _cancelBooking(String bookingId, String hotelName) async {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Annuler la réservation'),
          content: Text(
            'Voulez-vous vraiment annuler votre réservation à "$hotelName"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Non'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                setState(() => _isLoading = true);

                try {
                  // Mettre à jour dans la collection utilisateur
                  await _firestore
                      .collection('users')
                      .doc(_user!.uid)
                      .collection('bookings')
                      .doc(bookingId)
                      .update({
                        'bookingStatus': 'cancelled',
                        'cancelledAt': DateTime.now(),
                      });

                  // Mettre à jour dans la collection hôtel
                  final bookingSnapshot = await _firestore
                      .collection('users')
                      .doc(_user!.uid)
                      .collection('bookings')
                      .doc(bookingId)
                      .get();

                  final bookingData = bookingSnapshot.data();
                  final hotelId = bookingData?['hotelId'];

                  if (hotelId != null) {
                    await _firestore
                        .collection('hotel')
                        .doc(hotelId)
                        .collection('bookings')
                        .doc(bookingId)
                        .update({
                          'bookingStatus': 'cancelled',
                          'cancelledAt': DateTime.now(),
                        });
                  }

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Réservation annulée avec succès'),
                      backgroundColor: Colors.green,
                    ),
                  );

                  _loadUserBookings();
                } catch (e) {
                  setState(() => _isLoading = false);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: Text('Oui, annuler'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _getCurrentUser() async {
    _user = _auth.currentUser;
    if (_user == null) {
      // Rediriger vers la page de connexion
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      });
    }
  }

  List<DocumentSnapshot> _getFilteredBookings() {
    final now = DateTime.now();

    return _bookings.where((booking) {
      final data = booking.data() as Map<String, dynamic>;
      final checkInDateStr = data['checkInDate'] ?? '';
      final checkOutDateStr = data['checkOutDate'] ?? '';
      final bookingStatus = data['bookingStatus'] ?? 'confirmed';
      final checkInDate = DateTime.tryParse(checkInDateStr);
      final checkOutDate = DateTime.tryParse(checkOutDateStr);

      if (_selectedFilter == 'all') return true;
      if (_selectedFilter == 'upcoming') {
        return checkInDate != null &&
            checkInDate.isAfter(now) &&
            bookingStatus == 'confirmed';
      }
      if (_selectedFilter == 'past') {
        return checkOutDate != null &&
            checkOutDate.isBefore(now) &&
            bookingStatus == 'confirmed';
      }
      if (_selectedFilter == 'cancelled') {
        return bookingStatus == 'cancelled';
      }
      return true;
    }).toList();
  }

  Future<void> _loadUserBookings() async {
    setState(() => _isLoading = true);
    try {
      if (_user == null) {
        _getCurrentUser();
        return;
      }

      final bookingsSnapshot = await _firestore
          .collection('users')
          .doc(_user!.uid)
          .collection('bookings')
          .orderBy('createdAt', descending: true)
          .get();

      _bookings = bookingsSnapshot.docs;
    } catch (e) {
      print('Error loading bookings: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur de chargement: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _viewBookingDetails(
    String bookingId,
    Map<String, dynamic> data,
  ) async {
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Détails de la réservation'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailRow('ID:', bookingId),
                Divider(),
                _buildDetailRow('Hôtel:', data['hotelName'] ?? ''),
                _buildDetailRow('Adresse:', data['hotelAddress'] ?? ''),
                _buildDetailRow('Contact:', data['hotelContact'] ?? ''),
                Divider(),
                _buildDetailRow('Check-in:', data['checkInDate'] ?? ''),
                _buildDetailRow('Check-out:', data['checkOutDate'] ?? ''),
                _buildDetailRow('Nuits:', '${data['numberOfNights'] ?? 0}'),
                _buildDetailRow('Chambres:', '${data['numberOfRooms'] ?? 1}'),
                _buildDetailRow('Personnes:', '${data['numberOfGuests'] ?? 1}'),
                Divider(),
                _buildDetailRow(
                  'Total:',
                  '${(data['totalPrice'] ?? 0).toStringAsFixed(2)} €',
                ),
                _buildDetailRow(
                  'Statut paiement:',
                  data['paymentStatus'] ?? '',
                ),
                _buildDetailRow(
                  'Méthode paiement:',
                  data['paymentMethod'] ?? '',
                ),
                _buildDetailRow(
                  'Statut réservation:',
                  data['bookingStatus'] ?? '',
                ),
                Divider(),
                _buildDetailRow(
                  'Créée le:',
                  DateFormat('dd/MM/yyyy HH:mm').format(
                    (data['createdAt'] as Timestamp?)?.toDate() ??
                        DateTime.now(),
                  ),
                ),
                if (data['cancelledAt'] != null)
                  _buildDetailRow(
                    'Annulée le:',
                    DateFormat('dd/MM/yyyy HH:mm').format(
                      (data['cancelledAt'] as Timestamp?)?.toDate() ??
                          DateTime.now(),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Fermer'),
            ),
          ],
        );
      },
    );
  }
}
