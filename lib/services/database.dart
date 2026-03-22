import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class Databasemeethods {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ========== HOTEL METHODS ==========

  Future<void> addhotel(Map<String, dynamic> hotelData, String hotelId) async {
    try {
      // Ajouter l'ID du propriétaire
      final currentUser = _auth.currentUser;
      if (currentUser == null) throw Exception('User not authenticated');

      hotelData['ownerId'] = currentUser.uid;
      hotelData['ownerEmail'] = currentUser.email;
      hotelData['createdAt'] = FieldValue.serverTimestamp();
      hotelData['updatedAt'] = FieldValue.serverTimestamp();
      hotelData['isActive'] = true;
      hotelData['availableRooms'] = hotelData['totalRooms'] ?? 10;
      hotelData['rating'] = 0.0;
      hotelData['reviewCount'] = 0;
      hotelData['totalBookings'] = 0;
      hotelData['totalRevenue'] = 0.0;

      await _firestore.collection('hotel').doc(hotelId).set(hotelData);
      print('Hotel added successfully');
    } catch (e) {
      print('Error adding hotel: $e');
      rethrow;
    }
  }

  // ========== REVIEW METHODS ==========

  Future<void> addReview(Map<String, dynamic> reviewData) async {
    try {
      final reviewId = DateTime.now().millisecondsSinceEpoch.toString();
      final hotelId = reviewData['hotelId'];

      await _firestore
          .collection('hotel')
          .doc(hotelId)
          .collection('reviews')
          .doc(reviewId)
          .set({
            ...reviewData,
            'reviewId': reviewId,
            'createdAt': FieldValue.serverTimestamp(),
            'isVerified': false,
          });

      // Mettre à jour la note moyenne de l'hôtel
      await _updateHotelRating(hotelId);
    } catch (e) {
      print('Error adding review: $e');
      rethrow;
    }
  }

  // ========== FAVORITES METHODS ==========

  Future<void> addToFavorites(
    String userId,
    String hotelId,
    Map<String, dynamic> hotelData,
  ) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(hotelId)
          .set({
            ...hotelData,
            'addedAt': FieldValue.serverTimestamp(),
            'hotelId': hotelId,
          });
    } catch (e) {
      print('Error adding to favorites: $e');
      rethrow;
    }
  }

  // ========== USER METHODS ==========

  Future<void> addUserInfo(Map<String, dynamic> userInfo, String userId) async {
    try {
      await _firestore.collection('users').doc(userId).set(userInfo);
      print('User info added successfully');
    } catch (e) {
      print('Error adding user info: $e');
      rethrow;
    }
  }

  // ========== BOOKING METHODS ==========

  Future<void> createBooking(Map<String, dynamic> bookingData) async {
    try {
      final bookingId =
          bookingData['bookingId'] ??
          DateTime.now().millisecondsSinceEpoch.toString();

      // Ajouter des timestamps
      bookingData['createdAt'] = FieldValue.serverTimestamp();
      bookingData['updatedAt'] = FieldValue.serverTimestamp();

      // Sauvegarder dans la collection utilisateur
      await _firestore
          .collection('users')
          .doc(bookingData['userId'])
          .collection('bookings')
          .doc(bookingId)
          .set(bookingData);

      // Sauvegarder dans la collection hôtel
      await _firestore
          .collection('hotel')
          .doc(bookingData['hotelId'])
          .collection('bookings')
          .doc(bookingId)
          .set(bookingData);

      // Mettre à jour les statistiques de l'hôtel
      await _updateHotelStats(
        bookingData['hotelId'],
        bookingData['totalPrice'],
      );

      print('Booking created successfully');
    } catch (e) {
      print('Error creating booking: $e');
      rethrow;
    }
  }

  Future<void> deleteHotel(String hotelId) async {
    try {
      await _firestore.collection('hotel').doc(hotelId).delete();
    } catch (e) {
      print('Error deleting hotel: $e');
      rethrow;
    }
  }

  Future<void> deleteImage(String url) async {
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (e) {
      print('Error deleting image: $e');
    }
  }

  Future<List<DocumentSnapshot>> getAllHotels({
    int limit = 20,
    bool activeOnly = true,
  }) async {
    try {
      Query query = _firestore
          .collection('hotel')
          // Removed orderBy to prevent index errors
          .limit(limit);

      if (activeOnly) {
        query = query.where('isActive', isEqualTo: true);
      }

      final snapshot = await query.get();
      // Client-side sorting
      final docs = snapshot.docs;
      docs.sort((a, b) {
        final aTime =
            (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
        final bTime =
            (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
        if (aTime == null || bTime == null) return 0;
        return bTime.compareTo(aTime); // descending
      });
      return docs;
    } catch (e) {
      print('Error getting all hotels: $e');
      return [];
    }
  }

  Future<DocumentSnapshot?> getHotel(String hotelId) async {
    try {
      return await _firestore.collection('hotel').doc(hotelId).get();
    } catch (e) {
      print('Error getting hotel: $e');
      return null;
    }
  }

  Future<List<DocumentSnapshot>> getHotelBookings(String hotelId) async {
    try {
      final snapshot = await _firestore
          .collection('hotel')
          .doc(hotelId)
          .collection('bookings')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs;
    } catch (e) {
      print('Error getting hotel bookings: $e');
      return [];
    }
  }

  Future<List<DocumentSnapshot>> getHotelReviews(String hotelId) async {
    try {
      final snapshot = await _firestore
          .collection('hotel')
          .doc(hotelId)
          .collection('reviews')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs;
    } catch (e) {
      print('Error getting hotel reviews: $e');
      return [];
    }
  }

  Future<List<DocumentSnapshot>> getHotelsByOwner(String ownerId) async {
    try {
      final snapshot = await _firestore
          .collection('hotel')
          .where('ownerId', isEqualTo: ownerId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs;
    } catch (e) {
      print('Error getting hotels by owner: $e');
      return [];
    }
  }

  // ========== ANALYTICS METHODS ==========

  Future<Map<String, dynamic>> getOwnerAnalytics(String ownerId) async {
    try {
      final hotels = await getHotelsByOwner(ownerId);

      int totalBookings = 0;
      double totalRevenue = 0.0;
      int pendingBookings = 0;
      int activeHotels = 0;

      for (var hotel in hotels) {
        final data = hotel.data() as Map<String, dynamic>;

        // Correction pour totalBookings - convertir explicitement en int
        final bookingsCount = data['totalBookings'];
        totalBookings += (bookingsCount is int)
            ? bookingsCount
            : (bookingsCount is double)
            ? bookingsCount.toInt()
            : (bookingsCount as num).toInt();

        // Correction pour totalRevenue
        final revenue = data['totalRevenue'];
        totalRevenue += (revenue is double)
            ? revenue
            : (revenue is int)
            ? revenue.toDouble()
            : (revenue as num).toDouble();

        if (data['isActive'] == true) activeHotels++;

        // Récupérer les bookings en attente
        final bookings = await getHotelBookings(hotel.id);

        // Correction pour pendingBookings
        pendingBookings += bookings.where((b) {
          final bookingData = b.data() as Map<String, dynamic>;
          return bookingData['bookingStatus'] == 'pending' ||
              bookingData['paymentStatus'] == 'pending';
        }).length;
      }

      return {
        'totalHotels': hotels.length,
        'activeHotels': activeHotels,
        'totalBookings': totalBookings,
        'totalRevenue': totalRevenue,
        'pendingBookings': pendingBookings,
        'averageRating': hotels.isNotEmpty
            ? hotels.map((h) => h['rating'] ?? 0.0).reduce((a, b) => a + b) /
                  hotels.length
            : 0.0,
      };
    } catch (e) {
      print('Error getting owner analytics: $e');
      return {};
    }
  }

  Future<List<DocumentSnapshot>> getUserBookings(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('bookings')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs;
    } catch (e) {
      print('Error getting user bookings: $e');
      return [];
    }
  }

  Future<List<DocumentSnapshot>> getUserFavorites(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .orderBy('addedAt', descending: true)
          .get();

      return snapshot.docs;
    } catch (e) {
      print('Error getting user favorites: $e');
      return [];
    }
  }

  Stream<List<DocumentSnapshot>> getUserFavoritesStream(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('favorites')
        .orderBy('addedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs);
  }

  Future<Map<String, dynamic>?> getUserInfo(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e) {
      print('Error getting user info: $e');
      return null;
    }
  }

  Future<bool> isHotelInFavorites(String userId, String hotelId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(hotelId)
          .get();

      return doc.exists;
    } catch (e) {
      print('Error checking favorites: $e');
      return false;
    }
  }

  Future<void> removeFromFavorites(String userId, String hotelId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorites')
          .doc(hotelId)
          .delete();
    } catch (e) {
      print('Error removing from favorites: $e');
      rethrow;
    }
  }

  Future<List<DocumentSnapshot>> searchHotels(String query) async {
    try {
      final snapshot = await _firestore
          .collection('hotel')
          .where('isActive', isEqualTo: true)
          .get();

      return snapshot.docs.where((doc) {
        final data = doc.data();
        final hotelName = data['hotelName']?.toString().toLowerCase() ?? '';
        final address = data['address']?.toString().toLowerCase() ?? '';
        final description = data['description']?.toString().toLowerCase() ?? '';
        final searchQuery = query.toLowerCase();

        return hotelName.contains(searchQuery) ||
            address.contains(searchQuery) ||
            description.contains(searchQuery);
      }).toList();
    } catch (e) {
      print('Error searching hotels: $e');
      return [];
    }
  }

  Future<void> updateBookingStatus(
    String bookingId,
    String userId,
    String hotelId,
    String status,
  ) async {
    try {
      final updateData = {
        'bookingStatus': status,
        'updatedAt': FieldValue.serverTimestamp(),
        if (status == 'cancelled') 'cancelledAt': FieldValue.serverTimestamp(),
      };

      // Mettre à jour dans la collection utilisateur
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('bookings')
          .doc(bookingId)
          .update(updateData);

      // Mettre à jour dans la collection hôtel
      await _firestore
          .collection('hotel')
          .doc(hotelId)
          .collection('bookings')
          .doc(bookingId)
          .update(updateData);
    } catch (e) {
      print('Error updating booking status: $e');
      rethrow;
    }
  }

  Future<void> updateHotel(String hotelId, Map<String, dynamic> updates) async {
    try {
      updates['updatedAt'] = FieldValue.serverTimestamp();
      await _firestore.collection('hotel').doc(hotelId).update(updates);
    } catch (e) {
      print('Error updating hotel: $e');
      rethrow;
    }
  }

  Future<void> updateUserInfo(
    String userId,
    Map<String, dynamic> updates,
  ) async {
    try {
      await _firestore.collection('users').doc(userId).update(updates);
    } catch (e) {
      print('Error updating user info: $e');
      rethrow;
    }
  }

  // ========== STORAGE METHODS ==========

  Future<String> uploadImage(File image, String path) async {
    try {
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = _storage.ref().child('$path/$fileName');
      final uploadTask = ref.putFile(image);
      final snapshot = await uploadTask.whenComplete(() {});
      final downloadUrl = await snapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print('Error uploading image: $e');
      rethrow;
    }
  }

  Future<void> _updateHotelRating(String hotelId) async {
    try {
      final reviewsSnapshot = await _firestore
          .collection('hotel')
          .doc(hotelId)
          .collection('reviews')
          .get();

      if (reviewsSnapshot.docs.isNotEmpty) {
        double totalRating = 0;
        int reviewCount = 0;

        for (var doc in reviewsSnapshot.docs) {
          final data = doc.data();
          final rating = data['rating'] ?? 0.0;
          if (rating > 0) {
            totalRating += rating;
            reviewCount++;
          }
        }

        if (reviewCount > 0) {
          final averageRating = totalRating / reviewCount;

          await _firestore.collection('hotel').doc(hotelId).update({
            'rating': averageRating,
            'reviewCount': reviewCount,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
    } catch (e) {
      print('Error updating hotel rating: $e');
    }
  }

  // ========== PRIVATE METHODS ==========

  Future<void> _updateHotelStats(String hotelId, double bookingAmount) async {
    try {
      final hotelRef = _firestore.collection('hotel').doc(hotelId);

      await _firestore.runTransaction((transaction) async {
        final hotelDoc = await transaction.get(hotelRef);
        if (hotelDoc.exists) {
          final currentData = hotelDoc.data() as Map<String, dynamic>;

          final currentBookings = (currentData['totalBookings'] ?? 0) + 1;
          final currentRevenue =
              (currentData['totalRevenue'] ?? 0.0) + bookingAmount;
          final currentAvailableRooms =
              (currentData['availableRooms'] ?? 0) - 1;

          transaction.update(hotelRef, {
            'totalBookings': currentBookings,
            'totalRevenue': currentRevenue,
            'availableRooms': currentAvailableRooms,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      });
    } catch (e) {
      print('Error updating hotel stats: $e');
    }
  }
}
