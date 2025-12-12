import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiService {
  /// BASE_URL viene del .env
  /// Ejemplo recomendado:
  /// BASE_URL=http://192.168.0.5:8000/api
  static String get baseUrl {
    return dotenv.env['BASE_URL'] ?? 'http://192.168.0.5:8000/api';
  }

  /// ===========================
  ///  USUARIO
  /// ===========================
  // Obtener información del usuario autenticado
  static Future<Map<String, dynamic>> getUserInfo(String token) async {
    // baseUrl suele ser .../api → sacamos solo la parte del host
    final apiBase = baseUrl.split('/api').first;
    final url = Uri.parse('$apiBase/api/user/me/');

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
        throw Exception(
          'Error al obtener información del usuario: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  /// ===========================
  ///  ÁREAS COMUNES
  /// ===========================
  // Obtener áreas comunes
  static Future<List<dynamic>> getAreas(String token) async {
    final url = Uri.parse('$baseUrl/areas/');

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
        throw Exception(
          'Error al obtener áreas: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  /// ===========================
  ///  RESERVAS
  /// ===========================
  // Obtener reservas del propietario
  static Future<List<dynamic>> getReservas(
    String token,
    int propietarioId,
  ) async {
    final url = Uri.parse('$baseUrl/reservas/?propietario=$propietarioId');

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
        throw Exception(
          'Error al obtener reservas: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  // Crear reserva
  static Future<Map<String, dynamic>> createReserva(
    String token,
    Map<String, dynamic> data,
  ) async {
    final url = Uri.parse('$baseUrl/reservas/');

    try {
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(data),
      );

      if (response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        final errorBody = json.decode(response.body);
        throw Exception('Error al crear reserva: $errorBody');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  // Cancelar reserva
  static Future<Map<String, dynamic>> cancelReserva(
    String token,
    int reservaId,
  ) async {
    final url = Uri.parse('$baseUrl/reservas/$reservaId/cancelar/');

    try {
      final response = await http.patch(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception(
          'Error al cancelar reserva: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  // Confirmar reserva (sin pago, desde panel admin)
  static Future<Map<String, dynamic>> confirmarReserva(
    String token,
    int reservaId,
  ) async {
    final url = Uri.parse('$baseUrl/reservas/$reservaId/confirm/');

    try {
      final response = await http.patch(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception(
          'Error al confirmar reserva: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  /// ===========================
  ///  PAGOS (Stripe via Django)
  /// ===========================
  // Crear Payment Intent
  static Future<Map<String, dynamic>> createPaymentIntent({
    required String token,
    required int reservaId,
    required double amount,
  }) async {
    final url = Uri.parse('$baseUrl/pagos/create-payment-intent/');

    print('🔗 [Flutter] POST $url');
    print('📦 [Flutter] Body: {reserva_id: $reservaId, amount: $amount}');

    try {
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

      print(
          '📡 [Flutter] Status createPaymentIntent: ${response.statusCode}');
      print('📦 [Flutter] Response: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception(
          'Error al crear PaymentIntent: '
          '${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Error de conexión al crear PaymentIntent: $e');
    }
  }

  // Confirmar pago
  static Future<Map<String, dynamic>> confirmPayment({
    required String token,
    required String paymentIntentId,
    required String cardNumber,
    required String expMonth,
    required String expYear,
    required String cvc,
  }) async {
    final url = Uri.parse('$baseUrl/pagos/confirm-payment/');

    print('🔗 [Flutter] POST $url');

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

      print('📡 [Flutter] Status confirmPayment: ${response.statusCode}');
      print('📦 [Flutter] Response: ${response.body}');

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception(
          'Error al confirmar pago: '
          '${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Error de conexión al confirmar pago: $e');
    }
  }

  // Historial de pagos del propietario
  static Future<Map<String, dynamic>> getPaymentHistory({
    required String token,
    required int propietarioId,
  }) async {
    final url =
        Uri.parse('$baseUrl/pagos/historial/?propietario=$propietarioId');

    print('🔗 [Flutter] GET $url');

    try {
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('📡 [Flutter] Status paymentHistory: ${response.statusCode}');
      print('📦 [Flutter] Response: ${response.body}');

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception(
          'Error al obtener historial de pagos: '
          '${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Error de conexión al obtener historial: $e');
    }
  }
}

        