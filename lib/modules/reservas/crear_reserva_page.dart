import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';

class CrearReservaPage extends StatefulWidget {
  final String accessToken;
  final int propietarioId;

  const CrearReservaPage({
    super.key,
    required this.accessToken,
    required this.propietarioId,
  });

  @override
  State<CrearReservaPage> createState() => _CrearReservaPageState();
}

class _CrearReservaPageState extends State<CrearReservaPage> {
  List<dynamic> _areas = [];
  bool _isLoadingAreas = true;

  // Controladores del formulario
  int? _selectedAreaId;
  DateTime? _selectedDate;
  TimeOfDay? _horaInicio;
  TimeOfDay? _horaFin;
  int _numPersonas = 1;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadAreas();
  }

  Future<void> _loadAreas() async {
    try {
      final areas = await ApiService.getAreas(widget.accessToken);
      setState(() {
        _areas = areas;
        _isLoadingAreas = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingAreas = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar áreas: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _createReserva() async {
    if (_selectedAreaId == null ||
        _selectedDate == null ||
        _horaInicio == null ||
        _horaFin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Por favor completa todos los campos'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Validar que hora fin sea después de hora inicio
    final inicio = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _horaInicio!.hour,
      _horaInicio!.minute,
    );
    final fin = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _horaFin!.hour,
      _horaFin!.minute,
    );

    if (fin.isBefore(inicio) || fin.isAtSameMomentAs(inicio)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('La hora de fin debe ser posterior a la hora de inicio'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final data = {
        'propietario': widget.propietarioId,
        'area': _selectedAreaId,
        'fecha': DateFormat('yyyy-MM-dd').format(_selectedDate!),
        'hora_inicio': '${_horaInicio!.hour.toString().padLeft(2, '0')}:${_horaInicio!.minute.toString().padLeft(2, '0')}',
        'hora_fin': '${_horaFin!.hour.toString().padLeft(2, '0')}:${_horaFin!.minute.toString().padLeft(2, '0')}',
        'num_personas': _numPersonas,
      };

      await ApiService.createReserva(widget.accessToken, data);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Reserva creada exitosamente'),
            backgroundColor: Colors.green,
          ),
        );

        // Volver a la pantalla anterior después de un breve delay
        await Future.delayed(Duration(milliseconds: 1500));
        if (mounted) {
          Navigator.pop(context, true); // true indica que se creó una reserva
        }
      }
    } catch (e) {
      setState(() {
        _isSubmitting = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al crear reserva: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 4),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Reservar Área'),
        backgroundColor: Color(0xFFF59E0B),
        foregroundColor: Colors.white,
      ),
      body: _isLoadingAreas
          ? Center(child: CircularProgressIndicator(color: Color(0xFFF59E0B)))
          : SingleChildScrollView(
              padding: EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Nueva Reserva',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Completa los datos para reservar un área común',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  SizedBox(height: 24),
                  _buildFormularioReserva(),
                ],
              ),
            ),
    );
  }

  Widget _buildFormularioReserva() {
    return Container(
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Selector de área
          Text(
            'Área Común',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          SizedBox(height: 8),
          DropdownButtonFormField<int>(
            value: _selectedAreaId,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
            ),
            hint: Text('Selecciona un área'),
            items: _areas.map<DropdownMenuItem<int>>((area) {
              return DropdownMenuItem<int>(
                value: area['id'],
                child: Text(area['nombre']),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedAreaId = value;
              });
            },
          ),

          SizedBox(height: 16),

          // Selector de fecha
          Text(
            'Fecha',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          SizedBox(height: 8),
          InkWell(
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(Duration(days: 90)),
              );
              if (date != null) {
                setState(() {
                  _selectedDate = date;
                });
              }
            },
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _selectedDate == null
                        ? 'Selecciona una fecha'
                        : DateFormat('dd/MM/yyyy').format(_selectedDate!),
                    style: TextStyle(
                      color: _selectedDate == null
                          ? Colors.grey[600]
                          : Colors.black,
                    ),
                  ),
                  Icon(Icons.calendar_today, color: Color(0xFFF59E0B)),
                ],
              ),
            ),
          ),

          SizedBox(height: 16),

          // Selectores de hora
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hora Inicio',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (time != null) {
                          setState(() {
                            _horaInicio = time;
                          });
                        }
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _horaInicio == null
                                  ? '00:00'
                                  : _horaInicio!.format(context),
                              style: TextStyle(
                                color: _horaInicio == null
                                    ? Colors.grey[600]
                                    : Colors.black,
                              ),
                            ),
                            Icon(Icons.access_time,
                                color: Color(0xFFF59E0B)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hora Fin',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (time != null) {
                          setState(() {
                            _horaFin = time;
                          });
                        }
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _horaFin == null
                                  ? '00:00'
                                  : _horaFin!.format(context),
                              style: TextStyle(
                                color: _horaFin == null
                                    ? Colors.grey[600]
                                    : Colors.black,
                              ),
                            ),
                            Icon(Icons.access_time,
                                color: Color(0xFFF59E0B)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 16),

          // Número de personas
          Text(
            'Número de Personas',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                onPressed: () {
                  if (_numPersonas > 1) {
                    setState(() {
                      _numPersonas--;
                    });
                  }
                },
                icon: Icon(Icons.remove_circle_outline),
                color: Color(0xFFF59E0B),
              ),
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _numPersonas.toString(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    _numPersonas++;
                  });
                },
                icon: Icon(Icons.add_circle_outline),
                color: Color(0xFFF59E0B),
              ),
            ],
          ),

          // Mostrar información de tarifa si hay área seleccionada
          if (_selectedAreaId != null) ...[
            SizedBox(height: 16),
            _buildTarifaInfo(),
          ],

          SizedBox(height: 24),

          // Botón de crear reserva
          ElevatedButton(
            onPressed: _isSubmitting ? null : _createReserva,
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFFF59E0B),
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              disabledBackgroundColor: Color(0xFFF59E0B).withOpacity(0.5),
            ),
            child: _isSubmitting
                ? SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    'Crear Reserva',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTarifaInfo() {
    final area = _areas.firstWhere((a) => a['id'] == _selectedAreaId);
    final tarifa = area['tarifa_hora'];
    final tipoCobro = area['tipo_cobro'] ?? 'por_hora';
    
    String mensaje = '';
    if (tipoCobro == 'pago_unico') {
      mensaje = 'Tarifa: Bs $tarifa (pago único)';
    } else if (tipoCobro == 'pago_fijo') {
      mensaje = 'Tarifa: Bs $tarifa por persona (pago fijo)';
    } else {
      mensaje = 'Tarifa: Bs $tarifa/hora/persona';
    }

    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Color(0xFFF59E0B).withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Color(0xFFF59E0B)),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              mensaje,
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
