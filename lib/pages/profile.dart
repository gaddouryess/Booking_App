import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  User? _user;
  Map<String, dynamic>? _userData;
  bool _isLoading = true;
  bool _isEditing = false;
  File? _profileImage;

  // Contrôleurs pour l'édition
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  // Couleurs
  final Color _primaryColor = Color(0xFF6A11CB);
  final Color _secondaryColor = Color(0xFF2575FC);
  final Color _backgroundColor = Color(0xFFF8F9FA);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: _buildAppBar(),
      body: _isLoading
          ? _buildLoadingState()
          : _isEditing
          ? _buildEditProfileForm()
          : _buildProfileView(),
    );
  }

  @override
  void initState() {
    super.initState();
    _getCurrentUser();
    _loadUserData();
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: Text(
        'Mon Profil',
        style: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      backgroundColor: _primaryColor,
      centerTitle: true,
      elevation: 0,
      automaticallyImplyLeading: true,
    );
  }

  Widget _buildEditField(
    String label,
    TextEditingController controller, {
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: controller,
                decoration: InputDecoration(
                  hintText: 'Entrez votre $label',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: _primaryColor, width: 2),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 15,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
                keyboardType: keyboardType,
              ),
            ),
            if (label == 'Adresse') ...[
              SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: _primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: IconButton(
                  icon: Icon(Icons.my_location, color: _primaryColor),
                  onPressed: _getCurrentLocation,
                  tooltip: 'Utiliser ma position actuelle',
                ),
              ),
            ],
          ],
        ),
        SizedBox(height: 20),
      ],
    );
  }

  Widget _buildEditProfileForm() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        children: [
          SizedBox(height: 20),
          _buildProfileImage(),
          SizedBox(height: 30),
          _buildEditField('Prénom', _firstNameController),
          _buildEditField('Nom', _lastNameController),
          _buildEditField(
            'Numéro de téléphone',
            _phoneController,
            keyboardType: TextInputType.phone,
          ),
          _buildEditField('Adresse', _addressController),
          SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _isEditing = false;
                      _initializeControllers();
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    side: BorderSide(color: Colors.grey[300]!),
                  ),
                  child: Text(
                    'Annuler',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              SizedBox(width: 15),
              Expanded(
                child: ElevatedButton(
                  onPressed: _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    padding: EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Sauvegarder',
                          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ],
          ),
          SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: _primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: _primaryColor),
      ),
      title: Text(
        label,
        style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[600]),
      ),
      subtitle: Text(
        value.isNotEmpty ? value : 'Non spécifié',
        style: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: Colors.grey[800],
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
            'Chargement du profil...',
            style: GoogleFonts.inter(fontSize: 16, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileImage() {
    final imageUrl = _userData?['profileImage'];

    return GestureDetector(
      onTap: _pickProfileImage,
      child: Stack(
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: _profileImage != null
                  ? Image.file(_profileImage!, fit: BoxFit.cover)
                  : imageUrl != null && imageUrl.isNotEmpty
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
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey[200],
                          child: Icon(
                            Icons.person,
                            size: 60,
                            color: Colors.grey[400],
                          ),
                        );
                      },
                    )
                  : Container(
                      color: Colors.grey[200],
                      child: Icon(
                        Icons.person,
                        size: 60,
                        color: Colors.grey[400],
                      ),
                    ),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _primaryColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Icon(Icons.camera_alt, size: 18, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileView() {
    String fullName =
        '${_userData?['firstName'] ?? ''} ${_userData?['lastName'] ?? ''}'
            .trim();
    if (fullName.isEmpty && _user?.displayName != null) {
      fullName = _user!.displayName!;
    }
    final email = _userData?['email'] ?? _user?.email ?? 'Non spécifié';
    final phone = _userData?['phone'] ?? 'Non spécifié';
    final address = _userData?['address'] ?? 'Non spécifié';

    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        children: [
          SizedBox(height: 20),
          _buildProfileImage(),
          SizedBox(height: 20),
          Text(
            fullName.isNotEmpty ? fullName : 'Utilisateur',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 5),
          Text(
            email,
            style: GoogleFonts.inter(fontSize: 16, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 30),
          Card(
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              children: [
                _buildInfoItem('Nom complet', fullName, Icons.person),
                Divider(height: 0, indent: 70),
                _buildInfoItem('Email', email, Icons.email),
                Divider(height: 0, indent: 70),
                _buildInfoItem('Téléphone', phone, Icons.phone),
                Divider(height: 0, indent: 70),
                _buildInfoItem('Adresse', address, Icons.location_on),
              ],
            ),
          ),
          SizedBox(height: 40),
          if (!_isEditing)
            Column(
              children: [
                ElevatedButton.icon(
                  onPressed: () => setState(() => _isEditing = true),
                  icon: Icon(Icons.edit, size: 20),
                  label: Text('Modifier le profil'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                SizedBox(height: 15),
                OutlinedButton.icon(
                  onPressed: _logout,
                  icon: Icon(Icons.logout, size: 20, color: Colors.red),
                  label: Text(
                    'Déconnexion',
                    style: TextStyle(color: Colors.red),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    side: BorderSide(color: Colors.red),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled;
      LocationPermission permission;

      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Les services de localisation sont désactivés.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Les permissions de localisation sont refusées'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Les permissions sont définitivement refusées.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() => _isLoading = true);

      final position = await Geolocator.getCurrentPosition();
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final address = [
          place.street,
          place.locality,
          place.country,
        ].where((e) => e != null && e.isNotEmpty).join(', ');

        setState(() {
          _addressController.text = address;
        });
      }
    } catch (e) {
      print('Error getting location: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la récupération de la localisation'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _getCurrentUser() async {
    _user = _auth.currentUser;
  }

  void _initializeControllers() {
    _firstNameController.text = _userData?['firstName'] ?? '';
    _lastNameController.text = _userData?['lastName'] ?? '';
    _phoneController.text = _userData?['phone'] ?? '';
    _addressController.text = _userData?['address'] ?? '';
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);
    try {
      if (_user == null) {
        _getCurrentUser();
        return;
      }

      final userDoc = await _firestore
          .collection('users')
          .doc(_user!.uid)
          .get();

      if (userDoc.exists) {
        _userData = userDoc.data();
        // Fallback to auth name if firestore name is empty
        if ((_userData?['firstName'] == null ||
                _userData!['firstName'].isEmpty) &&
            (_userData?['lastName'] == null ||
                _userData!['lastName'].isEmpty) &&
            _user!.displayName != null) {
          final nameParts = _user!.displayName!.split(' ');
          if (nameParts.isNotEmpty) {
            _userData!['firstName'] = nameParts.first;
            if (nameParts.length > 1) {
              _userData!['lastName'] = nameParts.sublist(1).join(' ');
            }
          }
        }
        _initializeControllers();
      } else {
        // Créer un profil utilisateur s'il n'existe pas
        String firstName = '';
        String lastName = '';
        if (_user!.displayName != null) {
          final nameParts = _user!.displayName!.split(' ');
          firstName = nameParts.first;
          if (nameParts.length > 1) {
            lastName = nameParts.sublist(1).join(' ');
          }
        }

        _userData = {
          'email': _user!.email,
          'firstName': firstName,
          'lastName': lastName,
          'phone': '',
          'address': '',
          'profileImage': '',
          'createdAt': DateTime.now(),
          'updatedAt': DateTime.now(),
        };
        await _firestore.collection('users').doc(_user!.uid).set(_userData!);
        _initializeControllers();
      }
    } catch (e) {
      print('Error loading user data: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur de chargement des données utilisateur'),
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
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/login',
                    (route) => false,
                  );
                } catch (e) {
                  print('Error logging out: $e');
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: Text('Déconnexion'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickProfileImage() async {
    try {
      // Demander confirmation si pas en mode édition
      if (!_isEditing) {
        bool confirm =
            await showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: Text('Changer la photo'),
                content: Text('Voulez-vous changer votre photo de profil ?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text('Annuler'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                    ),
                    child: Text('Changer'),
                  ),
                ],
              ),
            ) ??
            false;

        if (!confirm) return;

        // Activer le mode édition si on change la photo
        setState(() {
          _isEditing = true;
        });
      }

      final pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 800,
        maxHeight: 800,
      );

      if (pickedFile != null) {
        setState(() {
          _profileImage = File(pickedFile.path);
        });
        await _uploadProfileImage();
      }
    } catch (e) {
      print('Error picking image: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la sélection de l\'image: $e'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _saveProfile() async {
    if (_user == null) return;

    try {
      setState(() => _isLoading = true);

      final updatedData = {
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'updatedAt': DateTime.now(),
      };

      await _firestore.collection('users').doc(_user!.uid).update(updatedData);

      // Mettre à jour localement
      _userData?.addAll(updatedData);

      setState(() => _isEditing = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profil mis à jour avec succès'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print('Error saving profile: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la sauvegarde: $e'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _uploadProfileImage() async {
    if (_profileImage == null || _user == null) return;

    try {
      setState(() => _isLoading = true);

      // Supprimer l'ancienne image si elle existe et si c'est une image Firebase
      final oldImageUrl = _userData?['profileImage'];
      if (oldImageUrl != null &&
          oldImageUrl.isNotEmpty &&
          oldImageUrl.contains('firebasestorage')) {
        try {
          // Utiliser un essai pour la suppression car l'objet peut ne plus exister
          Reference oldRef = FirebaseStorage.instance.refFromURL(oldImageUrl);
          await oldRef.delete().catchError((e) {
            print('Note: Old image not found or already deleted: $e');
          });
        } catch (e) {
          print('Error getting ref for old image: $e');
        }
      }

      // Upload la nouvelle image
      final fileName =
          'profile_${_user!.uid}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = _storage.ref().child('profile_images/$fileName');
      await ref.putFile(_profileImage!);
      final imageUrl = await ref.getDownloadURL();

      // Mettre à jour dans Firestore
      await _firestore.collection('users').doc(_user!.uid).update({
        'profileImage': imageUrl,
        'updatedAt': DateTime.now(),
      });

      // Mettre à jour localement
      _userData?['profileImage'] = imageUrl;

      setState(() => _isEditing = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Photo de profil mise à jour avec succès'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print('Error uploading image: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors du téléchargement de l\'image: $e'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }
}
