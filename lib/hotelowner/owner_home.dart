import 'package:booking_app/hotelowner/hotel_detail.dart';
import 'package:booking_app/pages/detail_page.dart';
import 'package:booking_app/services/database.dart';
import 'package:booking_app/services/shared_pref.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class OwnerHome extends StatefulWidget {
  const OwnerHome({super.key});

  @override
  State<OwnerHome> createState() => _OwnerHomeState();
}

class _OwnerHomeState extends State<OwnerHome> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Databasemeethods _database = Databasemeethods();

  User? _user;
  int _currentIndex = 0;
  bool _isLoading = true;
  DocumentSnapshot? _ownerHotel;
  List<DocumentSnapshot> _bookings = [];
  List<DocumentSnapshot> _reviews = [];
  Map<String, dynamic>? _userData; // Store fetched user data

  // Statistiques
  int _totalBookings = 0;
  double _totalRevenue = 0.0;
  double _revenueToday = 0.0;
  double _revenueWeek = 0.0;
  double _revenueMonth = 0.0;
  int _pendingPayments = 0;
  double _occupancyRate = 0.0;

  // Filtres
  String _bookingFilter = 'all'; // all, today, week, month
  String _paymentFilter = 'all'; // all, paid, pending

  // Couleurs du thème
  final Color _primaryColor = Color(0xFF6A11CB);
  final Color _secondaryColor = Color(0xFF2575FC);
  final Color _accentColor = Color(0xFFFF6B6B);
  final Color _successColor = Color(0xFF4CAF50);
  final Color _warningColor = Color(0xFFFF9800);
  final Color _backgroundColor = Color(0xFFF8F9FA);
  final Color _cardColor = Colors.white;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: _buildAppBar(),
      body: _buildBody(),
      floatingActionButton: _buildFloatingActionButton(),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  // Méthodes d'initialisation
  @override
  void initState() {
    super.initState();
    _user = _auth.currentUser;
    _loadOwnerData();
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(icon, color: color ?? _primaryColor),
      title: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 16,
          color: color ?? Colors.grey[800],
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.inter(fontSize: 14, color: Colors.grey[600]),
      ),
      trailing: Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }

  Widget _buildAnalyticsTab() {
    final analytics = _calculateAnalytics();

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Analytiques',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          SizedBox(height: 20),

          // Statistiques détaillées
          GridView.count(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            childAspectRatio: 1.3,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            children: [
              _buildStatCard(
                icon: Icons.trending_up,
                value: '${analytics['occupancyRate'].toStringAsFixed(1)}%',
                label: 'Occupation',
                color: _successColor,
                trend: '',
              ),
              _buildStatCard(
                icon: Icons.attach_money,
                value: '${analytics['averageRevenue'].toStringAsFixed(0)}€',
                label: 'Rev. Moyen',
                color: _primaryColor,
                trend: '',
              ),
              _buildStatCard(
                icon: Icons.people,
                value: analytics['averageGuests'].toStringAsFixed(1),
                label: 'Clients',
                color: _secondaryColor,
                trend: '',
              ),
              _buildStatCard(
                icon: Icons.star,
                value: analytics['averageRating'].toStringAsFixed(1),
                label: 'Note',
                color: Colors.amber,
                trend: '',
              ),
            ],
          ),
          SizedBox(height: 24),

          // Performances
          // We removed the gradient header and heavy containers as requested for simplification
          // Instead we just show the crucial stats cleanly
          Text(
            'Revenus par période',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[800],
            ),
          ),
          SizedBox(height: 12),

          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.grey[200]!),
            ),
            child: Column(
              children: [
                _buildSimplePeriodRow(
                  'Aujourd\'hui',
                  _revenueToday,
                  _revenueToday > 0,
                ),
                Divider(height: 1),
                _buildSimplePeriodRow(
                  'Cette semaine',
                  _revenueWeek,
                  _revenueWeek > 0,
                ),
                Divider(height: 1),
                _buildSimplePeriodRow(
                  'Ce mois',
                  _revenueMonth,
                  _revenueMonth > 0,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.white,
            child: Icon(Icons.business, size: 18, color: _primaryColor),
          ),
          SizedBox(width: 12),
          Flexible(
            child: Text(
              'Dashboard Propriétaire',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      backgroundColor: _primaryColor,
      elevation: 2,
      actions: [
        IconButton(
          icon: Icon(Icons.notifications_none, color: Colors.white),
          onPressed: _showNotifications,
        ),
        PopupMenuButton(
          icon: Icon(Icons.more_vert, color: Colors.white),
          itemBuilder: (context) => [
            PopupMenuItem(
              onTap: _loadOwnerData,
              child: Row(
                children: [
                  Icon(Icons.refresh, color: _primaryColor),
                  SizedBox(width: 8),
                  Text('Actualiser'),
                ],
              ),
            ),
            PopupMenuItem(
              child: Row(
                children: [
                  Icon(Icons.help_outline, color: _primaryColor),
                  SizedBox(width: 8),
                  Text('Aide & Support'),
                ],
              ),
              onTap: () => _showHelpDialog(),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBody() {
    return IndexedStack(
      index: _currentIndex,
      children: [
        _buildDashboardTab(),
        _buildBookingsTab(),
        _buildAnalyticsTab(),
        _buildProfileTab(),
      ],
    );
  }

  Widget _buildBookingCard(DocumentSnapshot booking) {
    final data = booking.data() as Map<String, dynamic>;
    final bookingId = booking.id;
    final paymentStatus = data['paymentStatus'] ?? 'pending';
    final bookingStatus = data['bookingStatus'] ?? 'confirmed';
    final totalPrice = (data['totalPrice'] ?? 0).toDouble();
    DateTime checkIn;
    dynamic checkInRaw = data['checkInDate'];
    if (checkInRaw is Timestamp) {
      checkIn = checkInRaw.toDate();
    } else if (checkInRaw is String) {
      // Handle DD/MM/YYYY format if necessary, or ISO8601
      try {
        checkIn = DateFormat('dd/MM/yyyy').parse(checkInRaw);
      } catch (e) {
        checkIn = DateTime.tryParse(checkInRaw) ?? DateTime.now();
      }
    } else {
      checkIn = DateTime.now();
    }

    DateTime checkOut;
    dynamic checkOutRaw = data['checkOutDate'];
    if (checkOutRaw is Timestamp) {
      checkOut = checkOutRaw.toDate();
    } else if (checkOutRaw is String) {
      try {
        checkOut = DateFormat('dd/MM/yyyy').parse(checkOutRaw);
      } catch (e) {
        checkOut = DateTime.tryParse(checkOutRaw) ?? DateTime.now();
      }
    } else {
      checkOut = DateTime.now();
    }
    final guestName = data['userName'] ?? 'Client';
    final numberOfGuests = data['numberOfGuests'] ?? 1;
    final numberOfRooms = data['numberOfRooms'] ?? 1;

    return Card(
      margin: EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () => _viewBookingDetails(bookingId, data),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header avec statut
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(
                        bookingStatus,
                      ).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _getStatusColor(bookingStatus),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      _getStatusText(bookingStatus),
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _getStatusColor(bookingStatus),
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: paymentStatus == 'paid'
                          ? _successColor.withValues(alpha: 0.1)
                          : _warningColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      paymentStatus == 'paid' ? 'Payé' : 'À payer',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: paymentStatus == 'paid'
                            ? _successColor
                            : _warningColor,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),

              // Infos client
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: _primaryColor.withValues(alpha: 0.1),
                    child: Icon(Icons.person, color: _primaryColor),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          guestName,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[800],
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          '$numberOfGuests personne(s) • $numberOfRooms chambre(s)',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),

              // Dates
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Arrivée',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          _formatDate(checkIn),
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[800],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 30, child: VerticalDivider()),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Départ',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          _formatDate(checkOut),
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[800],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 30, child: VerticalDivider()),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          '${totalPrice.toStringAsFixed(2)} €',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16),

              // Actions
              if (bookingStatus == 'confirmed')
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            _updateBookingStatus(bookingId, 'cancelled'),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: _accentColor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Annuler',
                          style: GoogleFonts.inter(
                            color: _accentColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _markAsPaid(bookingId),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Marquer payé',
                          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBookingListItem(DocumentSnapshot booking) {
    final data = booking.data() as Map<String, dynamic>;
    final paymentStatus = data['paymentStatus'] ?? 'pending';
    final totalPrice = (data['totalPrice'] ?? 0).toDouble();
    // Use _formatDate for safe handling of any date type
    final checkIn = _formatDate(data['checkInDate']);
    final guestName = data['userName'] ?? 'Client';
    final numberOfGuests = data['numberOfGuests'] ?? 1;

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                guestName.substring(0, 1).toUpperCase(),
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _primaryColor,
                ),
              ),
            ),
          ),
          SizedBox(width: 12),

          // Infos
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  guestName,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '$checkIn • $numberOfGuests personne(s)',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),

          // Montant et statut
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${totalPrice.toStringAsFixed(2)} €',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.green[700],
                ),
              ),
              SizedBox(height: 4),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: paymentStatus == 'paid'
                      ? _successColor.withValues(alpha: 0.1)
                      : _warningColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  paymentStatus == 'paid' ? 'Payé' : 'En attente',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: paymentStatus == 'paid'
                        ? _successColor
                        : _warningColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBookingsTab() {
    return Column(
      children: [
        // Filtres
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 5,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _bookingFilter,
                  items: [
                    DropdownMenuItem(value: 'all', child: Text('Toutes')),
                    DropdownMenuItem(
                      value: 'today',
                      child: Text('Aujourd\'hui'),
                    ),
                    DropdownMenuItem(
                      value: 'week',
                      child: Text('Cette semaine'),
                    ),
                    DropdownMenuItem(value: 'month', child: Text('Ce mois')),
                  ],
                  onChanged: (value) {
                    setState(() => _bookingFilter = value!);
                    _filterBookings();
                  },
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Période',
                    labelStyle: GoogleFonts.inter(fontSize: 12),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _paymentFilter,
                  items: [
                    DropdownMenuItem(
                      value: 'all',
                      child: Text('Tous les paiements'),
                    ),
                    DropdownMenuItem(value: 'paid', child: Text('Payés')),
                    DropdownMenuItem(
                      value: 'pending',
                      child: Text('En attente'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() => _paymentFilter = value!);
                    _filterBookings();
                  },
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Statut',
                    labelStyle: GoogleFonts.inter(fontSize: 12),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Liste des réservations
        Expanded(
          child: _isLoading
              ? Center(child: CircularProgressIndicator(color: _primaryColor))
              : _bookings.isEmpty
              ? _buildEmptyBookingsTab()
              : RefreshIndicator(
                  onRefresh: _loadOwnerData,
                  child: ListView.builder(
                    padding: EdgeInsets.all(16),
                    itemCount: _bookings.length,
                    itemBuilder: (context, index) {
                      return _buildBookingCard(_bookings[index]);
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: Offset(0, -5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: _primaryColor,
          unselectedItemColor: Colors.grey[600],
          selectedLabelStyle: GoogleFonts.inter(fontSize: 12),
          unselectedLabelStyle: GoogleFonts.inter(fontSize: 12),
          showSelectedLabels: true,
          showUnselectedLabels: true,
          items: [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard),
              label: 'Tableau de bord',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bookmark),
              label: 'Réservations',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.analytics),
              label: 'Analytiques',
            ),
            BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardTab() {
    return RefreshIndicator(
      onRefresh: _loadOwnerData,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header avec bienvenue
            _buildWelcomeHeader(),
            SizedBox(height: 20),

            // Statistiques
            _buildStatsGrid(),
            SizedBox(height: 20),

            // Carte de l'hôtel
            if (_ownerHotel != null) _buildHotelCard(),
            if (_ownerHotel == null) _buildNoHotelCard(),

            // Aperçu rapide des réservations
            if (_bookings.isNotEmpty) _buildRecentBookings(),

            // Graphiques rapides
            if (_bookings.isNotEmpty) _buildQuickCharts(),
          ],
        ),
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
            label,
            style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          SizedBox(width: 8),
          Expanded(child: Text(value, style: GoogleFonts.inter(fontSize: 14))),
        ],
      ),
    );
  }

  Widget _buildEmptyBookings() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(Icons.bookmark_border, size: 60, color: Colors.grey[400]),
          SizedBox(height: 16),
          Text(
            'Aucune réservation',
            style: GoogleFonts.inter(
              fontSize: 16,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Les réservations apparaîtront ici',
            style: GoogleFonts.inter(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyBookingsTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: _primaryColor.withValues(alpha: 0.05),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.bookmark_border, size: 80, color: _primaryColor),
          ),
          SizedBox(height: 24),
          Text(
            'Aucune réservation',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          SizedBox(height: 12),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 48),
            child: Text(
              'Les réservations de votre hôtel apparaîtront ici. '
              'Assurez-vous que votre hôtel est actif et visible.',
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

  Widget _buildFloatingActionButton() {
    if (_currentIndex == 0 && _ownerHotel != null) {
      return FloatingActionButton.extended(
        onPressed: () => _navigateToAddHotel(),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        icon: Icon(Icons.add),
        label: Text('Nouvelle offre'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      );
    }
    return SizedBox();
  }

  Widget _buildHelpOption(
    IconData icon,
    String title,
    String subtitle, {
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: _primaryColor),
      title: Text(title, style: GoogleFonts.inter(fontSize: 14)),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[600]),
      ),
      onTap: onTap,
    );
  }

  Widget _buildHotelActionsSheet(String hotelId, Map<String, dynamic> data) {
    final isActive = data['isActive'] ?? true;

    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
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
            'Gérer l\'hôtel',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          SizedBox(height: 20),
          _buildActionTile(
            icon: Icons.edit,
            title: 'Modifier les détails',
            subtitle: 'Nom, prix, description, etc.',
            onTap: () {
              Navigator.pop(context);
              _navigateToAddHotel();
            },
          ),
          _buildActionTile(
            icon: Icons.photo,
            title: 'Modifier les photos',
            subtitle: 'Ajouter ou changer les images',
            onTap: () => _updateHotelPhotos(hotelId),
          ),
          _buildActionTile(
            icon: Icons.price_change,
            title: 'Gérer les prix',
            subtitle: 'Tarifs et promotions',
            onTap: () => _manageHotelPricing(hotelId, data),
          ),
          _buildActionTile(
            icon: isActive ? Icons.toggle_on : Icons.toggle_off,
            title: isActive ? 'Désactiver l\'hôtel' : 'Activer l\'hôtel',
            subtitle: isActive ? 'Masquer des recherches' : 'Rendre visible',
            onTap: () => _toggleHotelStatus(hotelId, isActive),
          ),
          _buildActionTile(
            icon: Icons.analytics,
            title: 'Statistiques détaillées',
            subtitle: 'Voir les performances',
            onTap: () => _viewDetailedAnalytics(hotelId),
          ),
          _buildActionTile(
            icon: Icons.delete,
            title: 'Supprimer l\'hôtel',
            subtitle: 'Action irréversible',
            color: _accentColor,
            onTap: () => _deleteHotel(hotelId, data['hotelName'] ?? ''),
          ),
          SizedBox(height: 20),
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              minimumSize: Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            child: Text('Annuler'),
          ),
        ],
      ),
    );
  }

  Widget _buildHotelCard() {
    final data = _ownerHotel!.data() as Map<String, dynamic>;
    final hotelId = _ownerHotel!.id;
    final hotelName = data['hotelName'] ?? 'Mon Hôtel';
    final address = data['address'] ?? 'Adresse non spécifiée';
    final price = data['nightlyRate'] ?? 0.0;
    final stars = data['stars'] ?? 1;
    final imageUrl = data['imageUrl'] ?? '';
    final rating = data['rating'] ?? 0.0;
    final reviewCount = data['reviewCount'] ?? 0;
    final isActive = data['isActive'] ?? true;
    final totalRooms = data['totalRooms'] ?? 0;
    final availableRooms = data['availableRooms'] ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header de la carte
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _primaryColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                Icon(Icons.hotel, color: _primaryColor),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Votre Hôtel',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[800],
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isActive
                        ? _successColor.withValues(alpha: 0.1)
                        : _accentColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isActive ? _successColor : _accentColor,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    isActive ? 'ACTIF' : 'INACTIF',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isActive ? _successColor : _accentColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Contenu
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Image
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.grey[200],
                        image: imageUrl.isNotEmpty
                            ? DecorationImage(
                                image: NetworkImage(imageUrl),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: imageUrl.isEmpty
                          ? Center(
                              child: Icon(
                                Icons.hotel,
                                size: 40,
                                color: Colors.grey[400],
                              ),
                            )
                          : null,
                    ),
                    SizedBox(width: 16),

                    // Infos
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hotelName,
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[900],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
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
                                    fontSize: 13,
                                    color: Colors.grey[600],
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),

                          Row(
                            children: [
                              Icon(Icons.star, size: 14, color: Colors.amber),
                              SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  '$stars étoiles',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: Colors.grey[700],
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              SizedBox(width: 16),
                              Icon(Icons.euro, size: 14, color: Colors.green),
                              SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  '${price.toStringAsFixed(2)} €/nuit',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: Colors.grey[700],
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),

                          Row(
                            children: [
                              Expanded(
                                child: _buildInfoChip(
                                  icon: Icons.king_bed,
                                  text: '$totalRooms chambres',
                                ),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: _buildInfoChip(
                                  icon: Icons.check_circle,
                                  text: '$availableRooms dispos',
                                  color: _successColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Notes et avis
                if (reviewCount > 0) ...[
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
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
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber[800],
                              ),
                            ),
                            SizedBox(width: 4),
                            Text(
                              '($reviewCount avis)',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],

                // Actions
                SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _viewHotelDetails(hotelId, data),
                        icon: Icon(Icons.visibility, size: 16),
                        label: Text('Voir détails'),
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
                    SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _editHotel(hotelId, data),
                        icon: Icon(Icons.edit, size: 16),
                        label: Text('Modifier'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryColor,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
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
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String text,
    Color? color,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (color ?? Colors.blue).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color ?? Colors.blue),
          SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: color ?? Colors.blue,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniChart({
    required String title,
    required String value,
    required String change,
    required bool isPositive,
  }) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[600]),
          ),
          SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          SizedBox(height: 4),
          Row(
            children: [
              Icon(
                isPositive ? Icons.trending_up : Icons.trending_down,
                size: 14,
                color: isPositive ? _successColor : _accentColor,
              ),
              SizedBox(width: 4),
              Text(
                change,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: isPositive ? _successColor : _accentColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNoHotelCard() {
    return Container(
      margin: EdgeInsets.only(bottom: 20),
      padding: EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: _primaryColor.withValues(alpha: 0.05),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.hotel_outlined, size: 80, color: _primaryColor),
          ),
          SizedBox(height: 24),
          Text(
            'Aucun hôtel ajouté',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Commencez par ajouter votre établissement pour gérer vos réservations et votre activité.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 15,
              color: Colors.grey[600],
              height: 1.5,
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _navigateToAddHotel,
            icon: Icon(Icons.add, size: 20),
            label: Text(
              'Ajouter mon hôtel',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationItem(
    String title,
    String message,
    String time,
    bool isUnread,
  ) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isUnread
              ? _primaryColor.withValues(alpha: 0.1)
              : Colors.grey[200],
          shape: BoxShape.circle,
        ),
        child: Icon(
          isUnread ? Icons.notifications_active : Icons.notifications_none,
          color: isUnread ? _primaryColor : Colors.grey[500],
        ),
      ),
      title: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: isUnread ? FontWeight.bold : FontWeight.w500,
          color: Colors.grey[800],
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[600]),
          ),
          SizedBox(height: 4),
          Text(
            time,
            style: GoogleFonts.inter(fontSize: 10, color: Colors.grey[500]),
          ),
        ],
      ),
      trailing: isUnread
          ? Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: _primaryColor,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }

  Widget _buildProfileOption({
    required IconData icon,
    required String title,
    Color? color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (color ?? _primaryColor).withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color ?? _primaryColor, size: 20),
      ),
      title: Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
      trailing: Icon(Icons.chevron_right, size: 20),
    );
  }

  Widget _buildProfileStat(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 15, color: Colors.grey[700]),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _primaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildProfileTab() {
    final userName =
        _userData?['name'] ??
        _user?.displayName?.split(' ').first ??
        'Propriétaire';
    final userEmail = _userData?['email'] ?? _user?.email ?? '';
    final userImage = _userData?['image'] ?? _user?.photoURL;

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          // Header du profil
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: _primaryColor.withValues(alpha: 0.1),
                      backgroundImage: userImage != null
                          ? NetworkImage(userImage)
                          : null,
                      child: userImage == null
                          ? Icon(Icons.person, size: 60, color: _primaryColor)
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _primaryColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: Icon(Icons.edit, size: 18, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20),
                Text(
                  userName,
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  userEmail,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: _primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.business, size: 16, color: _primaryColor),
                      SizedBox(width: 8),
                      Text(
                        'Propriétaire d\'hôtel',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 24),
                // Données personnelles
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey[200]!),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      _buildProfileStat(
                        'Nom complet',
                        _userData?['name'] ?? 'Non spécifié',
                      ),
                      Divider(height: 24),
                      _buildProfileStat(
                        'Email',
                        _userData?['email'] ?? userEmail,
                      ),
                      Divider(height: 24),
                      _buildProfileStat(
                        'Téléphone',
                        _userData?['phone'] ?? 'Non spécifié',
                      ),
                      Divider(height: 24),
                      _buildProfileStat(
                        'Adresse',
                        _userData?['address'] ?? 'Non spécifié',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20),

          // Statistiques personnelles
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildProfileStat('Hôtels', _ownerHotel != null ? '1' : '0'),
                Divider(),
                _buildProfileStat(
                  'Réservations totales',
                  _totalBookings.toString(),
                ),
                Divider(),
                _buildProfileStat(
                  'Revenu total',
                  '${_totalRevenue.toStringAsFixed(2)} €',
                ),
                Divider(),
                _buildProfileStat(
                  'Clients servis',
                  (_totalBookings * 2).toString(),
                ),
              ],
            ),
          ),
          SizedBox(height: 20),

          // Options
          Container(
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildProfileOption(
                  icon: Icons.notifications_outlined,
                  title: 'Notifications',
                  onTap: () => _showNotifications(),
                ),
                _buildProfileOption(
                  icon: Icons.help_outline,
                  title: 'Centre d\'aide',
                  onTap: () => _showHelpDialog(),
                ),
                _buildProfileOption(
                  icon: Icons.security_outlined,
                  title: 'Confidentialité',
                  onTap: () => _showPrivacyDialog(),
                ),
                _buildProfileOption(
                  icon: Icons.logout,
                  title: 'Déconnexion',
                  color: _accentColor,
                  onTap: () => _logout(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickCharts() {
    return Container(
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _primaryColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                Icon(Icons.insights, color: _primaryColor),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Aperçu des performances',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[800],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _buildMiniChart(
                    title: 'Occupation',
                    value: '${_occupancyRate.toStringAsFixed(1)}%',
                    change: '+2.4%',
                    isPositive: true,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: _buildMiniChart(
                    title: 'Revenu Mensuel',
                    value: '${_revenueMonth.toStringAsFixed(0)} €',
                    change: '+12%',
                    isPositive: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentBookings() {
    final recentBookings = _bookings.take(5).toList();

    return Container(
      margin: EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _primaryColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                Icon(Icons.bookmark, color: _primaryColor),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Réservations récentes',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[800],
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _currentIndex = 1),
                  child: Row(
                    children: [
                      Text(
                        'Tout voir',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: _primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward, size: 16, color: _primaryColor),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Liste
          Padding(
            padding: EdgeInsets.all(16),
            child: recentBookings.isEmpty
                ? _buildEmptyBookings()
                : Column(
                    children: recentBookings.map((booking) {
                      return _buildBookingListItem(booking);
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimplePeriodRow(String label, double amount, bool isUp) {
    return ListTile(
      title: Text(label, style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
      trailing: Text(
        '${amount.toStringAsFixed(0)}€',
        style: GoogleFonts.inter(
          fontWeight: FontWeight.bold,
          color: _primaryColor,
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    String? trend,
  }) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 24, color: color),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
              ),
              SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (trend != null)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: trend.startsWith('+')
                            ? _successColor.withValues(alpha: 0.1)
                            : _accentColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        trend,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: trend.startsWith('+')
                              ? _successColor
                              : _accentColor,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 0.9,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      children: [
        _buildStatCard(
          icon: Icons.bookmark,
          value: _totalBookings.toString(),
          label: 'Réservations',
          color: _primaryColor,
          trend: '+12%',
        ),
        _buildStatCard(
          icon: Icons.monetization_on,
          value: '${_totalRevenue.toStringAsFixed(2)} €',
          label: 'Revenu total',
          color: _successColor,
          trend: '+8.5%',
        ),
        _buildStatCard(
          icon: Icons.pending_actions,
          value: _pendingPayments.toString(),
          label: 'Paiements en attente',
          color: _warningColor,
          trend: '-3%',
        ),
        _buildStatCard(
          icon: Icons.hotel,
          value: '${_occupancyRate.toStringAsFixed(1)}%',
          label: 'Taux d\'occupation',
          color: _secondaryColor,
          trend: '+5.2%',
        ),
      ],
    );
  }

  Widget _buildWelcomeHeader() {
    final userName = _user?.displayName?.split(' ').first ?? 'Propriétaire';
    final currentHour = DateTime.now().hour;
    String greeting = 'Bonjour';

    if (currentHour < 12)
      greeting = 'Bonjour';
    else if (currentHour < 18)
      greeting = 'Bon après-midi';
    else
      greeting = 'Bonsoir';

    return Container(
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
            color: _primaryColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$greeting, $userName 👋',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  _ownerHotel != null
                      ? 'Voici votre tableau de bord'
                      : 'Commencez par ajouter votre hôtel',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                SizedBox(height: 16),
                if (_ownerHotel == null)
                  ElevatedButton(
                    onPressed: () => _navigateToAddHotel(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: _primaryColor,
                      padding: EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text('Ajouter un hôtel'),
                  ),
              ],
            ),
          ),
          SizedBox(width: 20),
          Icon(
            Icons.business_center,
            size: 80,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _calculateAnalytics() {
    if (_bookings.isEmpty) {
      return {
        'occupancyRate': 0.0,
        'averageRevenue': 0.0,
        'averageGuests': 0.0,
        'averageRating': 0.0,
      };
    }

    double totalRevenue = 0.0;
    int totalGuests = 0;
    int totalNights = 0;
    double totalRating = 0.0;
    int ratingCount = 0;

    for (var booking in _bookings) {
      final data = booking.data() as Map<String, dynamic>;
      final totalPrice = (data['totalPrice'] ?? 0).toDouble();
      final paymentStatus = data['paymentStatus'] ?? 'pending';
      if (paymentStatus == 'paid') {
        totalRevenue += totalPrice;
      }

      // Correction des conversions de type
      final guests = data['numberOfGuests'];
      final nights = data['numberOfNights'];

      totalGuests += guests is int ? guests : (guests as num?)?.toInt() ?? 1;
      totalNights += nights is int ? nights : (nights as num?)?.toInt() ?? 1;
    }

    for (var review in _reviews) {
      final data = review.data() as Map<String, dynamic>;
      totalRating += (data['rating'] ?? 0).toDouble();
      ratingCount++;
    }

    final hotelData = _ownerHotel?.data() as Map<String, dynamic>?;
    final totalRooms = hotelData?['totalRooms'] ?? 1;
    final occupancyRate = totalNights > 0
        ? (totalNights / (totalRooms * 30)) * 100
        : 0.0;

    return {
      'occupancyRate': occupancyRate,
      'averageRevenue': _bookings.isNotEmpty
          ? totalRevenue /
                _bookings
                    .where(
                      (b) =>
                          (b.data() as Map<String, dynamic>)['paymentStatus'] ==
                          'paid',
                    )
                    .length
          : 0.0,
      'averageGuests': totalGuests / _bookings.length,
      'averageRating': ratingCount > 0 ? totalRating / ratingCount : 0.0,
    };
  }

  void _calculateStatistics() {
    _totalBookings = _bookings.length;
    _totalRevenue = 0.0;
    _revenueToday = 0.0;
    _revenueWeek = 0.0;
    _revenueMonth = 0.0;
    _pendingPayments = 0;

    for (var booking in _bookings) {
      final data = booking.data() as Map<String, dynamic>;
      final totalPrice = (data['totalPrice'] ?? 0).toDouble();
      final paymentStatus = data['paymentStatus'] ?? 'pending';
      final bookingStatus = data['bookingStatus'] ?? 'confirmed';

      if (bookingStatus != 'cancelled') {
        if (paymentStatus == 'paid') {
          _totalRevenue += totalPrice;

          // Calculate period revenues
          try {
            dynamic createdAtRaw = data['createdAt'];
            DateTime? createdAt;

            if (createdAtRaw is Timestamp) {
              createdAt = createdAtRaw.toDate();
            } else if (createdAtRaw is String) {
              createdAt = DateTime.tryParse(createdAtRaw);
            }

            if (createdAt != null) {
              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);
              final bookingDate = DateTime(
                createdAt.year,
                createdAt.month,
                createdAt.day,
              );

              // Today
              if (bookingDate.isAtSameMomentAs(today)) {
                _revenueToday += totalPrice;
              }

              // This Week (last 7 days including today)
              if (now.difference(createdAt).inDays <= 7) {
                _revenueWeek += totalPrice;
              }

              // This Month
              if (now.year == createdAt.year && now.month == createdAt.month) {
                _revenueMonth += totalPrice;
              }
            }
          } catch (e) {
            // ignore date errors
          }
        } else if (paymentStatus == 'pending') {
          _pendingPayments++;
        }
      }
    }

    final hotelData = _ownerHotel?.data() as Map<String, dynamic>?;
    final totalRooms = hotelData?['totalRooms'] ?? 1;

    // Correction calculation for active rooms and occupancy
    int occupied = 0;
    for (var booking in _bookings) {
      final data = booking.data() as Map<String, dynamic>;
      final checkInStr = data['checkInDate'] ?? "";
      final checkOutStr = data['checkOutDate'] ?? "";
      final bookingStatus = data['bookingStatus'] ?? 'confirmed';

      if (bookingStatus == 'confirmed') {
        try {
          final checkIn = DateFormat('dd/MM/yyyy').parse(checkInStr);
          final checkOut = DateFormat('dd/MM/yyyy').parse(checkOutStr);
          final now = DateTime.now();
          if (now.isAfter(checkIn) && now.isBefore(checkOut)) {
            occupied += (data['numberOfRooms'] ?? 1) as int;
          }
        } catch (e) {
          // ignore parse errors
        }
      }
    }

    // Updated occupancy calculation
    _occupancyRate = totalRooms > 0 ? (occupied / totalRooms) * 100 : 0.0;
  }

  void _callSupport() {
    // Implémentation de l'appel
  }

  Future<void> _deleteHotel(String hotelId, String hotelName) async {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Supprimer l\'hôtel'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Êtes-vous sûr de vouloir supprimer "$hotelName" ?'),
              SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cette action est irréversible. Toutes les données seront définitivement supprimées.',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.red,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                setState(() => _isLoading = true);

                try {
                  await _database.deleteHotel(hotelId);

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Hôtel supprimé avec succès'),
                      backgroundColor: Colors.green,
                    ),
                  );

                  _loadOwnerData();
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  setState(() => _isLoading = false);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: Text('Supprimer'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editHotel(String hotelId, Map<String, dynamic> data) async {
    final result = await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return _buildHotelActionsSheet(hotelId, data);
      },
    );

    if (result == true) {
      _loadOwnerData();
    }
  }

  void _emailSupport() {
    // Implémentation de l'email
  }

  void _filterBookings() {
    // Implémentation du filtrage des réservations
    setState(() {});
  }

  String _formatDate(dynamic date) {
    if (date is Timestamp) {
      return DateFormat('dd/MM/yyyy').format(date.toDate());
    } else if (date is DateTime) {
      return DateFormat('dd/MM/yyyy').format(date);
    } else if (date is String) {
      try {
        final d = DateTime.parse(date);
        return DateFormat('dd/MM/yyyy').format(d);
      } catch (e) {
        return date;
      }
    }
    return date?.toString() ?? 'N/A';
  }

  // Méthodes utilitaires
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return _successColor;
      case 'pending':
        return _warningColor;
      case 'cancelled':
        return _accentColor;
      case 'completed':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return 'Confirmée';
      case 'pending':
        return 'En attente';
      case 'cancelled':
        return 'Annulée';
      case 'completed':
        return 'Terminée';
      default:
        return status;
    }
  }

  Future<void> _loadHotelData(String hotelId) async {
    try {
      // Charger les réservations
      final bookingsSnapshot = await _firestore
          .collection('hotel')
          .doc(hotelId)
          .collection('bookings')
          .orderBy('createdAt', descending: true)
          .get();

      _bookings = bookingsSnapshot.docs;

      // Charger les avis
      final reviewsSnapshot = await _firestore
          .collection('hotel')
          .doc(hotelId)
          .collection('reviews')
          .orderBy('createdAt', descending: true)
          .get();

      _reviews = reviewsSnapshot.docs;

      // Calculer les statistiques
      _calculateStatistics();
    } catch (e) {
      print('Error loading hotel data: $e');
    }
  }

  Future<void> _loadOwnerData() async {
    setState(() => _isLoading = true);
    try {
      if (_user == null) return;

      // Charger l'hôtel du propriétaire
      final hotelsQuery = await _firestore
          .collection('hotel')
          .where('ownerId', isEqualTo: _user!.uid)
          .limit(1)
          .get();

      // Charger les données utilisateur
      final userDoc = await _firestore
          .collection('users')
          .doc(_user!.uid)
          .get();
      if (userDoc.exists) {
        _userData = userDoc.data();
      }

      if (hotelsQuery.docs.isNotEmpty) {
        _ownerHotel = hotelsQuery.docs.first;
        await _loadHotelData(_ownerHotel!.id);
      } else {
        // Fallback: search by userId if ownerId failed
        final fallbackQuery = await _firestore
            .collection('hotel')
            .where('userId', isEqualTo: _user!.uid)
            .limit(1)
            .get();

        if (fallbackQuery.docs.isNotEmpty) {
          _ownerHotel = fallbackQuery.docs.first;
          await _loadHotelData(_ownerHotel!.id);
        } else {
          _ownerHotel = null;
          _bookings = [];
          _reviews = [];
          _resetStatistics();
        }
      }

      setState(() {});
    } catch (e) {
      print('Error loading owner data: $e');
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

  Future<void> _logout() async {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Déconnexion'),
          content: Text('Voulez-vous vraiment vous déconnecter ?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                try {
                  await _auth.signOut();
                  await SharedPreferenceHelper().logout();

                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/login',
                    (route) => false,
                  );
                } catch (e) {
                  print('Error logging out: $e');
                }
              },
              child: Text('Se déconnecter'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _manageHotelPricing(
    String hotelId,
    Map<String, dynamic> data,
  ) async {
    final currentPrice = data['nightlyRate'] ?? 0.0;
    final priceController = TextEditingController(
      text: currentPrice.toString(),
    );

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Gérer les prix'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: priceController,
                  decoration: InputDecoration(
                    labelText: 'Prix par nuit (€)',
                    prefixIcon: Icon(Icons.euro),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                SizedBox(height: 20),
                Divider(),
                SizedBox(height: 20),
                Text(
                  'Tarifs spéciaux',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 10),
                // Ajouter des champs pour les tarifs spéciaux ici
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newPrice = double.tryParse(priceController.text);
                if (newPrice != null && newPrice > 0) {
                  try {
                    await _firestore.collection('hotel').doc(hotelId).update({
                      'nightlyRate': newPrice,
                      'updatedAt': DateTime.now(),
                    });

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Prix mis à jour avec succès'),
                        backgroundColor: Colors.green,
                      ),
                    );

                    Navigator.pop(context);
                    _loadOwnerData();
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Erreur: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Veuillez entrer un prix valide'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: Text('Enregistrer'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _markAsPaid(String bookingId) async {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Marquer comme payé'),
          content: Text('Confirmez-vous que cette réservation a été payée ?'),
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
                  final bookingData =
                      _bookings.firstWhere((b) => b.id == bookingId).data()
                          as Map<String, dynamic>;

                  await _firestore
                      .collection('users')
                      .doc(bookingData['userId'])
                      .collection('bookings')
                      .doc(bookingId)
                      .update({
                        'paymentStatus': 'paid',
                        'isPaid': true,
                        'paidAt': DateTime.now(),
                      });

                  await _firestore
                      .collection('hotel')
                      .doc(bookingData['hotelId'])
                      .collection('bookings')
                      .doc(bookingId)
                      .update({
                        'paymentStatus': 'paid',
                        'isPaid': true,
                        'paidAt': DateTime.now(),
                      });

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Réservation marquée comme payée'),
                      backgroundColor: Colors.green,
                    ),
                  );

                  _loadOwnerData();
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: Text('Oui'),
            ),
          ],
        );
      },
    );
  }

  // Méthodes de navigation
  Future<void> _navigateToAddHotel() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HotelDetail(
          hotelData: _ownerHotel?.data() as Map<String, dynamic>?,
          hotelId: _ownerHotel?.id,
        ),
      ),
    );

    if (result == true) {
      _loadOwnerData();
    }
  }

  void _openFAQ() {
    // Navigation vers la FAQ
  }

  void _openLiveChat() {
    // Implémentation du chat
  }

  void _resetStatistics() {
    _totalBookings = 0;
    _totalRevenue = 0.0;
    _revenueToday = 0.0;
    _revenueWeek = 0.0;
    _revenueMonth = 0.0;
    _pendingPayments = 0;
    _occupancyRate = 0.0;
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Aide & Support'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Besoin d\'aide ? Voici comment nous contacter :',
                style: GoogleFonts.inter(fontSize: 15),
              ),
              SizedBox(height: 20),
              _buildHelpOption(
                Icons.phone,
                'Support téléphonique',
                '+216 52 001 103',
                onTap: () => _callSupport(),
              ),
              _buildHelpOption(
                Icons.email,
                'Email de support',
                'support@bookingapp.com',
                onTap: () => _emailSupport(),
              ),
              _buildHelpOption(
                Icons.chat,
                'Chat en direct',
                'Disponible 24/7',
                onTap: () => _openLiveChat(),
              ),
              _buildHelpOption(
                Icons.help,
                'FAQ',
                'Questions fréquentes',
                onTap: () => _openFAQ(),
              ),
            ],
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

  void _showNotifications() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Notifications'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                _buildNotificationItem(
                  'Nouvelle réservation',
                  'John Doe a réservé 2 nuits',
                  'Il y a 2 heures',
                  true,
                ),
                _buildNotificationItem(
                  'Paiement reçu',
                  'Réservation #12345 a été payée',
                  'Il y a 1 jour',
                  true,
                ),
                _buildNotificationItem(
                  'Nouvel avis',
                  'Nouvel avis de Sarah M.',
                  'Il y a 2 jours',
                  false,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Marquer tout comme lu'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Fermer'),
            ),
          ],
        );
      },
    );
  }

  void _showPrivacyDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Confidentialité'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Politique de confidentialité',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Nous prenons la protection de vos données très au sérieux. '
                  'Toutes vos informations sont cryptées et stockées en toute sécurité.',
                  style: GoogleFonts.inter(fontSize: 14, height: 1.5),
                ),
                SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => _viewPrivacyPolicy(),
                  child: Text('Voir la politique complète'),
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

  Future<void> _toggleHotelStatus(String hotelId, bool currentStatus) async {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            currentStatus ? 'Désactiver l\'hôtel' : 'Activer l\'hôtel',
          ),
          content: Text(
            currentStatus
                ? 'Votre hôtel ne sera plus visible dans les recherches. Les réservations existantes resteront actives.'
                : 'Votre hôtel sera visible dans les recherches et pourra recevoir de nouvelles réservations.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                setState(() => _isLoading = true);

                try {
                  await _firestore.collection('hotel').doc(hotelId).update({
                    'isActive': !currentStatus,
                    'updatedAt': DateTime.now(),
                  });

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        currentStatus
                            ? 'Hôtel désactivé avec succès'
                            : 'Hôtel activé avec succès',
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );

                  _loadOwnerData();
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: Text(currentStatus ? 'Désactiver' : 'Activer'),
            ),
          ],
        );
      },
    );
  }

  // Méthodes d'action
  Future<void> _updateBookingStatus(String bookingId, String status) async {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Confirmer la modification'),
          content: Text(
            status == 'cancelled'
                ? 'Voulez-vous vraiment annuler cette réservation ?'
                : 'Voulez-vous confirmer ce changement ?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                setState(() => _isLoading = true);

                try {
                  final bookingData =
                      _bookings.firstWhere((b) => b.id == bookingId).data()
                          as Map<String, dynamic>;

                  await _database.updateBookingStatus(
                    bookingId,
                    bookingData['userId'],
                    bookingData['hotelId'],
                    status,
                  );

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Statut mis à jour avec succès'),
                      backgroundColor: Colors.green,
                    ),
                  );

                  _loadOwnerData();
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: Text('Confirmer'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _updateHotelPhotos(String hotelId) async {
    // Implémentation de la mise à jour des photos
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Mettre à jour les photos'),
          content: Text('Cette fonctionnalité sera bientôt disponible.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('OK'),
            ),
          ],
        );
      },
    );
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
                _buildDetailRow('Client:', data['userName'] ?? ''),
                _buildDetailRow('Email:', data['userEmail'] ?? ''),
                _buildDetailRow('Téléphone:', data['userPhone'] ?? ''),
                Divider(),
                _buildDetailRow(
                  'Dates:',
                  '${data['checkInDate'] ?? ''} - ${data['checkOutDate'] ?? ''}',
                ),
                _buildDetailRow('Nuits:', '${data['numberOfNights'] ?? 1}'),
                _buildDetailRow('Chambres:', '${data['numberOfRooms'] ?? 1}'),
                _buildDetailRow('Personnes:', '${data['numberOfGuests'] ?? 1}'),
                Divider(),
                _buildDetailRow(
                  'Total:',
                  '${(data['totalPrice'] ?? 0).toDouble().toStringAsFixed(2)} €',
                ),
                _buildDetailRow(
                  'Statut paiement:',
                  data['paymentStatus'] ?? '',
                ),
                _buildDetailRow('Méthode:', data['paymentMethod'] ?? ''),
                _buildDetailRow(
                  'Statut réservation:',
                  data['bookingStatus'] ?? '',
                ),
                Divider(),
                _buildDetailRow('ID réservation:', bookingId),
                _buildDetailRow('Créée le:', _formatDate(data['createdAt'])),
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

  Future<void> _viewDetailedAnalytics(String hotelId) async {
    await showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          insetPadding: EdgeInsets.all(20),
          child: Container(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Analytiques détaillées',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 20),
                // Ajouter des graphiques détaillés ici
                SizedBox(
                  height: 300,
                  child: Center(
                    child: Text(
                      'Graphiques détaillés ici',
                      style: GoogleFonts.inter(color: Colors.grey[500]),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Fermer'),
                ),
              ],
            ),
          ),
        );
      },
    );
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
          userId: _user?.uid ?? '',
          // Suppression du paramètre isOwnerView si non supporté
        ),
      ),
    );
  }

  void _viewPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Politique de Confidentialité'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Dernière mise à jour : ${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
                  style: GoogleFonts.inter(
                    fontStyle: FontStyle.italic,
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  '1. Collecte des données',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Nous collectons les informations nécessaires au bon fonctionnement du service : nom, email, téléphone et données relatives à votre hôtel.',
                  style: GoogleFonts.inter(fontSize: 13),
                ),
                SizedBox(height: 12),
                Text(
                  '2. Utilisation des données',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Vos données sont utilisées pour gérer vos réservations, faciliter les paiements et améliorer nos services. Nous ne partageons pas vos données avec des tiers sans votre consentement.',
                  style: GoogleFonts.inter(fontSize: 13),
                ),
                SizedBox(height: 12),
                Text(
                  '3. Sécurité',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Nous utilisons des protocoles de sécurité avancés pour protéger vos informations personnelles et financières.',
                  style: GoogleFonts.inter(fontSize: 13),
                ),
                SizedBox(height: 12),
                Text(
                  '4. Contact',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Pour toute question concernant vos données, contactez notre support.',
                  style: GoogleFonts.inter(fontSize: 13),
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
