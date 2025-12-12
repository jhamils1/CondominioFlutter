import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class PaymentService {
  static String get baseUrl {
    return dotenv.env['BASE_URL'] ?? 'http://192.168.0.5:8000/api';
  }

  /// Crea un Payment Intent en el backend
  static Future<Map<String, dynamic>> createPaymentIntent({
    required String token,
    required int reservaId,
    required double monto,
  }) async {
    final url = Uri.parse('$baseUrl/pagos/create-payment-intent/');
    
    try {
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'reserva_id': reservaId,
          'amount': monto,
        }),
      );
      
      print('📡 Create Payment Intent Status: ${response.statusCode}');
      print('📦 Response: ${response.body}');
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        return {
          'success': true,
          'payment_intent_id': data['payment_intent_id'],
          'client_secret': data['client_secret'],
          'amount': data['amount'],
        };
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Error al crear Payment Intent');
      }
    } catch (e) {
      print('❌ Error en createPaymentIntent: $e');
      throw Exception('Error de conexión: $e');
    }
  }

  /// Confirma el pago con los datos de la tarjeta
  static Future<Map<String, dynamic>> confirmPayment({
    required String token,
    required String paymentIntentId,
    required String cardNumber,
    required int expMonth,
    required int expYear,
    required String cvc,
  }) async {
    final url = Uri.parse('$baseUrl/pagos/confirm-payment/');
    
    try {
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
      
      print('📡 Confirm Payment Status: ${response.statusCode}');
      print('📦 Response: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          'success': data['success'] ?? false,
          'message': data['message'] ?? 'Pago procesado',
          'pago_id': data['pago_id'],
        };
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Error al confirmar pago');
      }
    } catch (e) {
      print('❌ Error en confirmPayment: $e');
      throw Exception('Error de conexión: $e');
    }
  }

  /// Obtiene el historial de pagos del usuario
  static Future<List<dynamic>> getPaymentHistory({
    required String token,
  }) async {
    final url = Uri.parse('$baseUrl/pagos/historial/');
    
    try {
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Error al obtener historial de pagos');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }
}
