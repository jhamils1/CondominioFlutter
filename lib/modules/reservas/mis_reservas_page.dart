import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';

class MisReservasPage extends StatefulWidget {
  final String accessToken;
  final int propietarioId;

  const MisReservasPage({
    super.key,
    required this.accessToken,
    required this.propietarioId,
  });

  @override
  State<MisReservasPage> createState() => _MisReservasPageState();
}

class _MisReservasPageState extends State<MisReservasPage> {
  List<dynamic> _reservas = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReservas();
  }

  Future<void> _loadReservas() async {
    try {
      final reservas = await ApiService.getReservas(
        widget.accessToken,
        widget.propietarioId,
      );
      
      print('📦 Reservas recibidas: ${reservas.length}');
      if (reservas.isNotEmpty) {
        print('🔍 Primera reserva: ${reservas[0]}');
      }
      
      setState(() {
        _reservas = reservas;
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error al cargar reservas: $e');
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar reservas: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _cancelReserva(int reservaId) async {
    try {
      await ApiService.cancelReserva(widget.accessToken, reservaId);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Reserva cancelada'),
          backgroundColor: Colors.orange,
        ),
      );

      _loadReservas();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al cancelar reserva: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mis Reservas'),
        backgroundColor: Color(0xFF3B82F6),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadReservas,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Color(0xFF3B82F6)))
          : _reservas.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadReservas,
                  child: ListView.builder(
                    padding: EdgeInsets.all(16.0),
                    itemCount: _reservas.length,
                    itemBuilder: (context, index) {
                      final reserva = _reservas[index];
                      return _buildReservaCard(reserva);
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.event_busy,
              size: 64,
              color: Color(0xFF94A3B8),
            ),
            SizedBox(height: 16),
            Text(
              'No tienes reservas',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Crea tu primera reserva desde\n"Reservar Áreas"',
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
      final estado = reserva['estado'] ?? 'pendiente';
      Color estadoColor;
      Color estadoBgColor;
      
      switch (estado.toLowerCase()) {
        case 'confirmada':
          estadoColor = Color(0xFF10B981);
          estadoBgColor = Color(0xFF10B981).withOpacity(0.1);
          break;
        case 'cancelada':
          estadoColor = Color(0xFFEF4444);
          estadoBgColor = Color(0xFFEF4444).withOpacity(0.1);
          break;
        default:
          estadoColor = Color(0xFFF59E0B);
          estadoBgColor = Color(0xFFF59E0B).withOpacity(0.1);
      }

      final fecha = DateFormat('dd/MM/yyyy').format(DateTime.parse(reserva['fecha']));
      final areaNombre = reserva['area_nombre'] ?? 'Área';
      final horaInicio = reserva['hora_inicio']?.substring(0, 5) ?? '00:00';
      final horaFin = reserva['hora_fin']?.substring(0, 5) ?? '00:00';
      
      // Manejo robusto de costo_total que puede venir como String, int o double
      double costoTotal = 0.0;
      final costoRaw = reserva['costo_total'];
      if (costoRaw is num) {
        costoTotal = costoRaw.toDouble();
      } else if (costoRaw is String) {
        costoTotal = double.tryParse(costoRaw) ?? 0.0;
      }
      
      final numPersonas = reserva['num_personas'] ?? 1;

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  areaNombre,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: estadoBgColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  estado.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: estadoColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.calendar_today, size: 16, color: Color(0xFF64748B)),
              SizedBox(width: 8),
              Text(
                fecha,
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF64748B),
                ),
              ),
              SizedBox(width: 16),
              Icon(Icons.access_time, size: 16, color: Color(0xFF64748B)),
              SizedBox(width: 8),
              Text(
                '$horaInicio - $horaFin',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.people, size: 16, color: Color(0xFF64748B)),
                  SizedBox(width: 8),
                  Text(
                    '$numPersonas persona(s)',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              Text(
                'Bs ${costoTotal.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF10B981),
                ),
              ),
            ],
          ),
          if (estado.toLowerCase() == 'pendiente' ||
              estado.toLowerCase() == 'confirmada') ...[
            SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text('Cancelar Reserva'),
                      content: Text('¿Estás seguro de cancelar esta reserva?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('No'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _cancelReserva(reserva['id']);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                          child: Text('Sí, Cancelar'),
                        ),
                      ],
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text('Cancelar Reserva'),
              ),
            ),
          ],
        ],
      ),
    );
    } catch (e) {
      print('❌ Error al construir tarjeta de reserva: $e');
      return Container(
        margin: EdgeInsets.only(bottom: 12),
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Error al cargar esta reserva',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),
            Text(
              'Detalles: $e',
              style: TextStyle(
                fontSize: 12,
                color: Colors.red[700],
              ),
            ),
          ],
        ),
      );
    }
  }
}
