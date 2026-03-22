import 'package:flutter_dotenv/flutter_dotenv.dart';

String get cloudinaryApiKey => dotenv.env['CLOUDINARY_API_KEY'] ?? '';
String get cloudinaryApiSecret => dotenv.env['CLOUDINARY_API_SECRET'] ?? '';

// Cloudinary Configuration - loaded from .env file
String get cloudinaryCloudName => dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '';
String get cloudinaryUploadPreset =>
    dotenv.env['CLOUDINARY_UPLOAD_PRESET'] ?? '';

// Stripe API Keys - loaded from .env file
String get publishedkey => dotenv.env['STRIPE_PUBLISHABLE_KEY'] ?? '';
String get secretkey => dotenv.env['STRIPE_SECRET_KEY'] ?? '';
