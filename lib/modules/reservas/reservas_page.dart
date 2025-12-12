import 'package:flutter/material.dart';
import 'crear_reserva_page.dart';
import 'mis_reservas_page.dart';
import 'confirmaciones_page.dart';

class ReservasPage extends StatelessWidget {
  final String accessToken;
  final int? propietarioId;

  const ReservasPage({
    super.key,
    required this.accessToken,
    this.propietarioId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Reservas de Áreas Comunes'),
        backgroundColor: Color(0xFFF59E0B),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reservas de Áreas Comunes',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Reservas rápidas desde el móvil',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
              ),
            ),
            SizedBox(height: 24),
            _buildFeatureCard(
              context,
              icon: Icons.pool,
              title: 'Reservar Áreas',
              description: 'Reservas rápidas desde el móvil',
              color: Color(0xFFF59E0B),
              onTap: () {
                if (propietarioId == null) {
                  _showAccessDeniedDialog(context);
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CrearReservaPage(
                        accessToken: accessToken,
                        propietarioId: propietarioId!,
                      ),
                    ),
                  );
                }
              },
            ),
            SizedBox(height: 16),
            _buildFeatureCard(
              context,
              icon: Icons.check_circle,
              title: 'Confirmaciones',
              description: 'Confirmaciones y pagos de reservas',
              color: Color(0xFF10B981),
              onTap: () {
                if (propietarioId == null) {
                  _showAccessDeniedDialog(context);
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ConfirmacionesPage(
                        accessToken: accessToken,
                        propietarioId: propietarioId,
                      ),
                    ),
                  );
                }
              },
            ),
            SizedBox(height: 16),
            _buildFeatureCard(
              context,
              icon: Icons.schedule,
              title: 'Mis Reservas',
              description: 'Consulta tus reservas activas',
              color: Color(0xFF3B82F6),
              onTap: () {
                if (propietarioId == null) {
                  _showAccessDeniedDialog(context);
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MisReservasPage(
                        accessToken: accessToken,
                        propietarioId: propietarioId!,
                      ),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAccessDeniedDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B)),
            SizedBox(width: 8),
            Text('Acceso Denegado'),
          ],
        ),
        content: Text(
          'Solo propietarios e inquilinos pueden hacer reservas de áreas comunes.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Entendido'),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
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
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Color(0xFF94A3B8),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
