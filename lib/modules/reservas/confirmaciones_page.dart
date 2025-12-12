import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/api_service.dart';
import '../../services/payments/payment_service.dart';
import '../../ui/widgets/payments/pago_tarjeta_widget.dart';

class ConfirmacionesPage extends StatefulWidget {
  final String accessToken;
  final int? propietarioId;

  const ConfirmacionesPage({
    super.key,
    required this.accessToken,
    this.propietarioId,
  });

  @override
  State<ConfirmacionesPage> createState() => _ConfirmacionesPageState();
}

class _ConfirmacionesPageState extends State<ConfirmacionesPage> {
  List<dynamic> _reservasPendientes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReservasPendientes();
  }

  Future<void> _loadReservasPendientes() async {
    if (widget.propietarioId == null) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      final reservas = await ApiService.getReservas(
        widget.accessToken,
        widget.propietarioId!,
      );

      // Filtrar solo las reservas pendientes
      final pendientes = reservas
          .where(
            (r) => (r['estado'] ?? '').toString().toLowerCase() == 'pendiente',
          )
          .toList();

      print('📋 Reservas pendientes: ${pendientes.length}');

      setState(() {
        _reservasPendientes = pendientes;
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error al cargar reservas pendientes: $e');
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar reservas: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  void _mostrarDetallePago(Map<String, dynamic> reserva) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildDetallePagoModal(reserva),
    );
  }

  Future<void> _confirmarPago(Map<String, dynamic> reserva) async {
    try {
      // 1️⃣ Crear Payment Intent en Stripe (backend Django)
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      final costoTotal = _parseCosto(reserva['costo_total']);

      final paymentIntentResult = await PaymentService.createPaymentIntent(
        token: widget.accessToken,
        reservaId: reserva['id'] as int,
        monto: costoTotal,
      );

      if (!mounted) return;
      Navigator.pop(context); // cerrar loading

      if (paymentIntentResult['success'] != true) {
        throw Exception(
          paymentIntentResult['message'] ?? 'Error al crear payment intent',
        );
      }

      // 🔹 Tu backend responde: { success: true, data: { payment_intent_id: ... } }
      final data = paymentIntentResult['data'] as Map<String, dynamic>;
      final String paymentIntentId = data['payment_intent_id'] as String;

      // 2️⃣ Cerrar modal de detalle actual
      Navigator.pop(context);

      // 3️⃣ Mostrar widget de pago con tarjeta (datos van al backend)
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        backgroundColor: Colors.transparent,
        builder: (context) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: PagoTarjetaWidget(
            onSubmit: (cardNumber, expMonth, expYear, cvc) async {
              try {
                // Confirmar el pago con Stripe vía backend
                final result = await PaymentService.confirmPayment(
                  token: widget.accessToken,
                  paymentIntentId: paymentIntentId,
                  cardNumber: cardNumber,
                  expMonth: expMonth,
                  expYear: expYear,
                  cvc: cvc,
                );

                if (!mounted) return;
                Navigator.pop(context); // cerrar widget de pago

                if (result['success'] == true) {
                  // Pago exitoso
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: const [
                          Icon(Icons.check_circle, color: Colors.white),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text('¡Pago procesado exitosamente!'),
                          ),
                        ],
                      ),
                      backgroundColor: const Color(0xFF10B981),
                      duration: const Duration(seconds: 3),
                    ),
                  );

                  // Recargar lista
                  _loadReservasPendientes();
                } else {
                  throw Exception(
                    result['message'] ?? 'Error al procesar pago',
                  );
                }
              } catch (e) {
                if (!mounted) return;
                Navigator.pop(context); // cerrar widget de pago

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.white),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('Error: $e'),
                        ),
                      ],
                    ),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 5),
                  ),
                );
              }
            },
            onCancel: () {
              Navigator.pop(context);
            },
          ),
        ),
      );
    } catch (e) {
      print('❌ Error al procesar pago: $e');
      if (mounted) {
        // Cerrar sólo si hay algo que cerrar
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Error: $e'),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  double _parseCosto(dynamic costo) {
    if (costo is num) {
      return costo.toDouble();
    } else if (costo is String) {
      return double.tryParse(costo) ?? 0.0;
    }
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.propietarioId == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Confirmaciones'),
          backgroundColor: const Color(0xFF10B981),
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 64,
                  color: Color(0xFFF59E0B),
                ),
                SizedBox(height: 16),
                Text(
                  'No tienes acceso',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 8),
                Text(
                  'Solo propietarios e inquilinos pueden confirmar reservas',
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF64748B),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirmaciones'),
        backgroundColor: const Color(0xFF10B981),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadReservasPendientes,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF10B981)),
            )
          : _reservasPendientes.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadReservasPendientes,
                  child: ListView(
                    padding: const EdgeInsets.all(16.0),
                    children: [
                      const Text(
                        'Reservas por Confirmar',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Selecciona una reserva para proceder con el pago',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ..._reservasPendientes.map(
                        (reserva) => _buildReservaCard(
                          reserva as Map<String, dynamic>,
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(
              Icons.check_circle_outline,
              size: 64,
              color: Color(0xFF94A3B8),
            ),
            SizedBox(height: 16),
            Text(
              'No hay reservas pendientes',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Todas tus reservas están confirmadas o no tienes reservas pendientes de pago',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF94A3B8),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReservaCard(Map<String, dynamic> reserva) {
    try {
      final fecha =
          DateFormat('dd/MM/yyyy').format(DateTime.parse(reserva['fecha']));
      final areaNombre = reserva['area_nombre'] ?? 'Área';
      final horaInicio = reserva['hora_inicio']?.substring(0, 5) ?? '00:00';
      final horaFin = reserva['hora_fin']?.substring(0, 5) ?? '00:00';
      final costoTotal = _parseCosto(reserva['costo_total']);
      final numPersonas = reserva['num_personas'] ?? 1;

      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _mostrarDetallePago(reserva),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Título + estado
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          areaNombre,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'PENDIENTE',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFF59E0B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Fecha + horario
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        size: 16,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        fecha,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Icon(
                        Icons.access_time,
                        size: 16,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$horaInicio - $horaFin',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Personas + costo
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.people,
                            size: 16,
                            color: Color(0xFF64748B),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$numPersonas persona(s)',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Bs ${costoTotal.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Texto de ayuda
                  Row(
                    children: const [
                      Expanded(
                        child: Text(
                          'Toca para proceder con el pago',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 14,
                        color: Color(0xFF10B981),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (e) {
      print('❌ Error al construir tarjeta: $e');
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text('Error al cargar reserva'),
      );
    }
  }

  Widget _buildDetallePagoModal(Map<String, dynamic> reserva) {
    final fecha =
        DateFormat('dd/MM/yyyy').format(DateTime.parse(reserva['fecha']));
    final areaNombre = reserva['area_nombre'] ?? 'Área';
    final horaInicio = reserva['hora_inicio']?.substring(0, 5) ?? '00:00';
    final horaFin = reserva['hora_fin']?.substring(0, 5) ?? '00:00';
    final costoTotal = _parseCosto(reserva['costo_total']);
    final numPersonas = reserva['num_personas'] ?? 1;
    final codigoReserva = reserva['codigo_reserva'] ?? 'N/A';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pagos con Stripe',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Información de la reserva
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  areaNombre,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 16),
                _buildDetalleRow(
                  Icons.confirmation_number,
                  'Código',
                  codigoReserva,
                ),
                const SizedBox(height: 12),
                _buildDetalleRow(Icons.calendar_today, 'Fecha', fecha),
                const SizedBox(height: 12),
                _buildDetalleRow(
                  Icons.access_time,
                  'Horario',
                  '$horaInicio - $horaFin',
                ),
                const SizedBox(height: 12),
                _buildDetalleRow(
                  Icons.people,
                  'Personas',
                  '$numPersonas',
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total a Pagar:',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    Text(
                      'Bs ${costoTotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Botón de confirmar pago
          ElevatedButton(
            onPressed: () => _confirmarPago(reserva),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.payment, size: 20),
                SizedBox(width: 8),
                Text(
                  'Confirmar Pago',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Nota informativa
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF3B82F6).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: const [
                Icon(Icons.info_outline,
                    size: 20, color: Color(0xFF3B82F6)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Al confirmar el pago, tu reserva será procesada por administración',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
        ],
      ),
    );
  }

  Widget _buildDetalleRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF64748B)),
        const SizedBox(width: 12),
        Text(
          '$label:',
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
