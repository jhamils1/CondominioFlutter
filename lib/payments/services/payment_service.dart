import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class PaymentService {
  static String get baseUrl {
    return dotenv.env['BASE_URL'] ?? 'http://192.168.0.5:8000/api';
  }

  static String get stripeKey {
    return dotenv.env['STRIPE_PUBLISHABLE_KEY'] ?? '';
  }

  /// Crear PaymentIntent para una reserva
  static Future<Map<String, dynamic>> createPaymentIntent({
    required String token,
    required int reservaId,
    required double amount,
  }) async {
    final url = Uri.parse('$baseUrl/pagos/create-payment-intent/');
    
    try {
      print('🔄 Creando PaymentIntent para reserva $reservaId...');
      
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'reserva_id': reservaId,
          'amount': amount,
        }),
      );

      print('📡 Status: ${response.statusCode}');
      print('📦 Response: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'message': errorData['error'] ?? 'Error al crear PaymentIntent',
        };
      }
    } catch (e) {
      print('❌ Error en createPaymentIntent: $e');
      return {
        'success': false,
        'message': 'Error de conexión: $e',
      };
    }
  }

  /// Confirmar el pago con los datos de la tarjeta
  static Future<Map<String, dynamic>> confirmPayment({
    required String paymentIntentId,
    required String cardNumber,
    required String expMonth,
    required String expYear,
    required String cvc,
    required String token,
  }) async {
    final url = Uri.parse('$baseUrl/pagos/confirm-payment/');
    
    try {
      print('🔄 Confirmando pago con Stripe...');
      
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'payment_intent_id': paymentIntentId,
          'card_number': cardNumber,
          'exp_month': expMonth,
          'exp_year': expYear,
          'cvc': cvc,
        }),
      );

      print('📡 Status: ${response.statusCode}');
      print('📦 Response: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final errorData = json.decode(response.body);
        return {
          'success': false,
          'message': errorData['error'] ?? 'Error al confirmar el pago',
        };
      }
    } catch (e) {
      print('❌ Error en confirmPayment: $e');
      return {
        'success': false,
        'message': 'Error de conexión: $e',
      };
    }
  }

  /// Obtener historial de pagos del usuario
  static Future<Map<String, dynamic>> getPaymentHistory({
    required String token,
    required int propietarioId,
  }) async {
    final url = Uri.parse('$baseUrl/pagos/historial/?propietario=$propietarioId');
    
    try {
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        return {
          'success': false,
          'message': 'Error al obtener historial',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: $e',
      };
    }
  }
}
