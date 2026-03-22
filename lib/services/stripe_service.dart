import 'dart:convert';

import 'package:booking_app/services/constant.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:http/http.dart' as http;

class StripeService {
  Map<String, dynamic>? paymentIntent;

  Future<Map<String, dynamic>> createPaymentIntent(
    String amount,
    String currency,
  ) async {
    try {
      Map<String, dynamic> body = {
        'amount': _calculateAmount(amount),
        'currency': currency,
        'payment_method_types[]': 'card',
      };

      var response = await http.post(
        Uri.parse('https://api.stripe.com/v1/payment_intents'),
        headers: {
          'Authorization': 'Bearer $secretkey',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: body,
      );
      print('Payment Intent Body: ${response.body}');
      return jsonDecode(response.body);
    } catch (err) {
      print('Error creating payment intent: $err');
      throw Exception(err.toString());
    }
  }

  Future<void> displayPaymentSheet() async {
    try {
      await Stripe.instance.presentPaymentSheet();
      print('Payment Successful');
    } catch (e) {
      print('Error detecting payment: $e');
      throw Exception(e);
    }
  }

  Future<bool> makePayment(String amount, String currency) async {
    try {
      // 1. Create Payment Intent
      paymentIntent = await createPaymentIntent(amount, currency);

      // 2. Initialize Payment Sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: paymentIntent!['client_secret'],
          style: ThemeMode.light,
          merchantDisplayName: 'Booking App',
        ),
      );

      // 3. Display Payment Sheet
      await displayPaymentSheet();
      return true;
    } catch (e) {
      print('Error in makePayment: $e');
      return false;
    }
  }

  String _calculateAmount(String amount) {
    // Stripe expects amount in cents
    final a = (double.parse(amount) * 100).toInt();
    return a.toString();
  }
}
