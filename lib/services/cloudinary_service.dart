import 'dart:io';

import 'package:booking_app/services/constant.dart';
import 'package:cloudinary_public/cloudinary_public.dart';

class CloudinaryService {
  static CloudinaryPublic? _cloudinary;

  // Initialisation paresseuse sécurisée
  static CloudinaryPublic get _instance {
    if (_cloudinary == null) {
      final cloudName = cloudinaryCloudName;
      final uploadPreset = cloudinaryUploadPreset;

      if (cloudName.isEmpty || uploadPreset.isEmpty) {
        throw Exception(
          'Cloudinary credentials not configured. Please check your .env file.\n'
          'Required: CLOUDINARY_CLOUD_NAME and CLOUDINARY_UPLOAD_PRESET',
        );
      }

      // CloudinaryPublic utilise l'upload preset, pas l'API key
      _cloudinary = CloudinaryPublic(cloudName, uploadPreset, cache: false);
      print('✅ Cloudinary configured: $cloudName / $uploadPreset');
    }
    return _cloudinary!;
  }

  // Méthode pour obtenir l'URL de l'avatar
  static String getAvatarUrl(String? imageUrl, {int size = 150}) {
    if (imageUrl == null || imageUrl.isEmpty) {
      return 'https://ui-avatars.com/api/?name=User&background=6A11CB&color=fff&size=$size';
    }
    return _optimizeUrl(imageUrl, width: size, height: size);
  }

  // Méthode pour obtenir l'URL de l'hôtel
  static String getHotelImageUrl(
    String? imageUrl, {
    int width = 1200,
    int height = 800,
  }) {
    if (imageUrl == null || imageUrl.isEmpty) {
      return 'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=$width&h=$height&fit=crop';
    }
    return _optimizeUrl(imageUrl, width: width, height: height);
  }

  // Initialisation explicite (optionnelle)
  static Future<void> initialize() async {
    try {
      // Force l'initialisation
      _instance;
      print('✅ Cloudinary initialized successfully');
    } catch (e) {
      print('⚠️ Cloudinary initialization warning: $e');
      rethrow;
    }
  }

  // Test de connexion
  static Future<bool> testConnection() async {
    try {
      final testFile = await _createTestImage();
      final result = await uploadImage(testFile, folder: 'test');
      return result != null;
    } catch (e) {
      print('❌ Cloudinary test failed: $e');
      return false;
    }
  }

  // Upload d'image
  static Future<String?> uploadImage(
    File imageFile, {
    String folder = 'booking_app',
    int maxSizeMB = 10,
  }) async {
    try {
      // Vérification existence
      if (!await imageFile.exists()) {
        throw Exception('Le fichier image est introuvable: ${imageFile.path}');
      }

      // Vérification taille
      final sizeMB = await imageFile.length() / (1024 * 1024);
      if (sizeMB > maxSizeMB) {
        throw Exception(
          'Image trop lourde (${sizeMB.toStringAsFixed(2)} MB > $maxSizeMB MB)',
        );
      }

      // Vérification format
      final ext = imageFile.path.split('.').last.toLowerCase();
      if (!['jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
        throw Exception('Format $ext non supporté');
      }

      // Upload
      final response = await _instance.uploadFile(
        CloudinaryFile.fromFile(
          imageFile.path,
          resourceType: CloudinaryResourceType.Image,
          folder: folder,
        ),
      );

      print('✅ Upload réussi: ${response.secureUrl}');
      return response.secureUrl;
    } catch (e) {
      print('❌ Upload échoué: $e');
      rethrow;
    }
  }

  // Upload multiple
  static Future<List<String>> uploadMultipleImages(
    List<File> images, {
    String folder = 'booking_app',
  }) async {
    final urls = <String>[];

    for (var image in images) {
      try {
        final url = await uploadImage(image, folder: folder);
        if (url != null) urls.add(url);
      } catch (e) {
        print('⚠️ Failed to upload image: $e');
        // Continue avec les autres images
      }
    }

    return urls;
  }

  // Création image test
  static Future<File> _createTestImage() async {
    final tempDir = await Directory.systemTemp.createTemp();
    final file = File('${tempDir.path}/test.png');

    // PNG 1x1 transparent
    await file.writeAsBytes([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
      0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
      0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
      0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
      0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
      0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
      0x42, 0x60, 0x82,
    ]);

    return file;
  }

  // Helper method to optimize Cloudinary URLs
  static String _optimizeUrl(
    String url, {
    required int width,
    required int height,
  }) {
    if (!url.contains('cloudinary.com')) {
      return url;
    }

    const uploadPath = '/upload/';
    final index = url.indexOf(uploadPath);

    if (index == -1) return url;

    final start = url.substring(0, index + uploadPath.length);
    final end = url.substring(index + uploadPath.length);
    final transformation = 'w_$width,h_$height,c_fill,q_auto,f_auto';

    return '$start$transformation/$end';
  }
}
