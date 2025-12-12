import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/payment_service.dart';

class PagoTarjetaWidget extends StatefulWidget {
  final String paymentIntentId;
  final Map<String, dynamic> reservaData;
  final String token;
  final Function(Map<String, dynamic> data) onSuccess;
  final VoidCallback onCancel;

  const PagoTarjetaWidget({
    Key? key,
    required this.paymentIntentId,
    required this.reservaData,
    required this.token,
    required this.onSuccess,
    required this.onCancel,
  }) : super(key: key);

  @override
  State<PagoTarjetaWidget> createState() => _PagoTarjetaWidgetState();
}

class _PagoTarjetaWidgetState extends State<PagoTarjetaWidget> {
  final _formKey = GlobalKey<FormState>();
  
  final _cardNumberController = TextEditingController();
  final _expDateController = TextEditingController();
  final _cvcController = TextEditingController();
  
  final _cardNumberFocus = FocusNode();
  final _expDateFocus = FocusNode();
  final _cvcFocus = FocusNode();
  
  bool _isProcessing = false;
  String? _errorMessage;

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expDateController.dispose();
    _cvcController.dispose();
    _cardNumberFocus.dispose();
    _expDateFocus.dispose();
    _cvcFocus.dispose();
    super.dispose();
  }

  Future<void> _procesarPago() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      // Extraer mes y año de la fecha MM/YY
      final expDate = _expDateController.text.split('/');
      final expMonth = expDate[0];
      final expYear = expDate[1];

      final result = await PaymentService.confirmPayment(
        paymentIntentId: widget.paymentIntentId,
        cardNumber: _cardNumberController.text.replaceAll(' ', ''),
        expMonth: expMonth,
        expYear: expYear,
        cvc: _cvcController.text,
        token: widget.token,
      );

      if (!mounted) return;

      if (result['success']) {
        widget.onSuccess(result['data']);
      } else {
        setState(() {
          _errorMessage = result['message'] ?? 'Error al procesar el pago';
          _isProcessing = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Error: $e';
        _isProcessing = false;
      });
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

  String? _validateCardNumber(String? value) {
    if (value == null || value.isEmpty) {
      return 'Número de tarjeta requerido';
    }
    
    final cleaned = value.replaceAll(' ', '');
    if (cleaned.length != 16) {
      return 'Debe tener 16 dígitos';
    }
    
    if (!RegExp(r'^[0-9]+$').hasMatch(cleaned)) {
      return 'Solo números';
    }
    
    return null;
  }

  String? _validateExpDate(String? value) {
    if (value == null || value.isEmpty) {
      return 'Fecha requerida';
    }
    
    if (!value.contains('/') || value.length != 5) {
      return 'Formato MM/YY';
    }
    
    final parts = value.split('/');
    final month = int.tryParse(parts[0]);
    final year = int.tryParse(parts[1]);
    
    if (month == null || month < 1 || month > 12) {
      return 'Mes inválido';
    }
    
    final currentYear = DateTime.now().year % 100;
    if (year == null || year < currentYear) {
      return 'Año inválido';
    }
    
    return null;
  }

  String? _validateCVC(String? value) {
    if (value == null || value.isEmpty) {
      return 'CVC requerido';
    }
    
    if (value.length != 3 && value.length != 4) {
      return 'CVC inválido (3-4 dígitos)';
    }
    
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
      return 'Solo números';
    }
    
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final costoTotal = _parseCosto(widget.reservaData['costo_total']);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        width: MediaQuery.of(context).size.width,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
          maxWidth: 500,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Procesar Pago',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: _isProcessing ? null : widget.onCancel,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Resumen de la Reserva
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(0xFF10B981).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Color(0xFF10B981).withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.event_available, color: Color(0xFF10B981)),
                          const SizedBox(width: 8),
                          const Text(
                            'Resumen de la Reserva',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      
                      // Área
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Área:', style: TextStyle(color: Colors.black87)),
                          Expanded(
                            child: Text(
                              widget.reservaData['area_nombre'] ?? 'N/A',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      
                      // Fecha
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Fecha:', style: TextStyle(color: Colors.black87)),
                          Text(
                            widget.reservaData['fecha'] ?? 'N/A',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      
                      // Horario
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Horario:', style: TextStyle(color: Colors.black87)),
                          Text(
                            '${widget.reservaData['hora_inicio']?.substring(0, 5)} - ${widget.reservaData['hora_fin']?.substring(0, 5)}',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      
                      // Personas
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Personas:', style: TextStyle(color: Colors.black87)),
                          Text(
                            '${widget.reservaData['num_personas']} persona(s)',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      
                      // Estado
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Estado:', style: TextStyle(color: Colors.black87)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.orange[100],
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              widget.reservaData['estado'] ?? 'pendiente',
                              style: TextStyle(
                                color: Colors.orange[900],
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      
                      // Total a Pagar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total a Pagar:',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            'Bs ${costoTotal.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 20,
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
                
                // Título de Pago con Tarjeta
                Row(
                  children: [
                    const Icon(Icons.credit_card, color: Color(0xFF10B981)),
                    const SizedBox(width: 8),
                    const Text(
                      'Pago con Tarjeta',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Error message
                if (_errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red[300]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: Colors.red[700]),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(color: Colors.red[700]),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Card Number
                TextFormField(
                  controller: _cardNumberController,
                  focusNode: _cardNumberFocus,
                  style: const TextStyle(color: Colors.black87, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Número de Tarjeta',
                    labelStyle: const TextStyle(color: Colors.black87),
                    hintText: '4242 4242 4242 4242',
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    errorStyle: const TextStyle(color: Colors.red),
                    prefixIcon: const Icon(Icons.credit_card, color: Colors.black54),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Colors.grey),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.grey[400]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFF10B981), width: 2),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Colors.red),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  onChanged: (value) {
                    if (value.replaceAll(' ', '').length == 16) {
                      _expDateFocus.requestFocus();
                    }
                  },
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(16),
                    _CardNumberInputFormatter(),
                  ],
                  validator: _validateCardNumber,
                  enabled: !_isProcessing,
                ),
                const SizedBox(height: 16),

                // Expiration and CVC
                Row(
                  children: [
                    // Exp Date
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _expDateController,
                        focusNode: _expDateFocus,
                        style: const TextStyle(color: Colors.black87, fontSize: 16),
                        decoration: InputDecoration(
                          labelText: 'Fecha',
                          labelStyle: const TextStyle(color: Colors.black87),
                          hintText: 'MM/YY',
                          hintStyle: TextStyle(color: Colors.grey[400]),
                          errorStyle: const TextStyle(color: Colors.red),
                          prefixIcon: const Icon(Icons.calendar_today, color: Colors.black54),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: Colors.grey),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: Colors.grey[400]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: Color(0xFF10B981), width: 2),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: Colors.red),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        onChanged: (value) {
                          if (value.length == 5) {
                            _cvcFocus.requestFocus();
                          }
                        },
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                          _ExpiryDateInputFormatter(),
                        ],
                        validator: _validateExpDate,
                        enabled: !_isProcessing,
                      ),
                    ),
                    const SizedBox(width: 12),
                    
                    // CVC
                    Expanded(
                      child: TextFormField(
                        controller: _cvcController,
                        focusNode: _cvcFocus,
                        style: const TextStyle(color: Colors.black87, fontSize: 16),
                        decoration: InputDecoration(
                          labelText: 'CVV',
                          labelStyle: const TextStyle(color: Colors.black87),
                          hintText: '123',
                          hintStyle: TextStyle(color: Colors.grey[400]),
                          errorStyle: const TextStyle(color: Colors.red),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: Colors.grey),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: Colors.grey[400]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: Color(0xFF10B981), width: 2),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: Colors.red),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                        ],
                        validator: _validateCVC,
                        enabled: !_isProcessing,
                        obscureText: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Información de seguridad
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.lock_outline, size: 18, color: Colors.black54),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Pago seguro procesado por Stripe',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isProcessing ? null : widget.onCancel,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: BorderSide(
                            color: _isProcessing ? Colors.grey : const Color(0xFF10B981),
                            width: 2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Cancelar',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _isProcessing ? null : _procesarPago,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: _isProcessing ? 0 : 2,
                        ),
                        child: _isProcessing
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : const Text(
                                'Pagar Ahora',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Formatter para el número de tarjeta (añade espacios cada 4 dígitos)
class _CardNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;

    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      final nonZeroIndex = i + 1;
      if (nonZeroIndex % 4 == 0 && nonZeroIndex != text.length) {
        buffer.write(' ');
      }
    }

    final string = buffer.toString();
    return newValue.copyWith(
      text: string,
      selection: TextSelection.collapsed(offset: string.length),
    );
  }
}

// Formatter para la fecha de expiración (formato MM/YY)
class _ExpiryDateInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;

    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      if (i == 1 && text.length > 2) {
        buffer.write('/');
      }
    }

    final string = buffer.toString();
    return newValue.copyWith(
      text: string,
      selection: TextSelection.collapsed(offset: string.length),
    );
  }
}
