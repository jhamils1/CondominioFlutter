import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  String _errorMessage = '';
  bool _obscurePassword = true;

  // Función para hacer la solicitud HTTP de login
  Future<void> _login() async {
    if (_formKey.currentState?.validate() ?? false) {
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });

      // Obtener la URL del .env
      final String baseUrl = dotenv.env['BASE_URL'] ?? 'http://192.168.0.5:8000/api';
      final String url = '$baseUrl/token/';
      
      print('🔗 Conectando a: $url');
      
      final Map<String, String> headers = {
        'Content-Type': 'application/json',
      };

      final Map<String, String> body = {
        'username': _usernameController.text,
        'password': _passwordController.text,
      };

      try {
        // Realizamos la solicitud POST
        final response = await http.post(
          Uri.parse(url),
          headers: headers,
          body: json.encode(body),
        );

        print('📡 Status Code: ${response.statusCode}');
        print('📦 Response: ${response.body}');

        if (response.statusCode == 200) {
          // Si la respuesta es exitosa, manejamos los datos
          final data = json.decode(response.body);
          final accessToken = data['access'];
          final refreshToken = data['refresh'];

          print('✅ Access Token: $accessToken');
          print('✅ Refresh Token: $refreshToken');

          // Obtener información del usuario para verificar el rol
          // baseUrl es http://192.168.0.5:8000/api, necesitamos construir http://192.168.0.5:8000/api/user/me/
          final apiBase = baseUrl.split('/api').first; // http://192.168.0.5:8000
          final userInfoUrl = '$apiBase/api/user/me/';
          print('🔗 Obteniendo info de usuario: $userInfoUrl');
          
          final userResponse = await http.get(
            Uri.parse(userInfoUrl),
            headers: {
              'Authorization': 'Bearer $accessToken',
              'Content-Type': 'application/json',
            },
          );

          print('📡 User Info Status Code: ${userResponse.statusCode}');
          print('📦 User Info Response: ${userResponse.body}');

          if (userResponse.statusCode == 200) {
            final userData = json.decode(userResponse.body);
            final userRole = userData['rol'] ?? '';
            final userName = userData['username'] ?? _usernameController.text;
            final propietarioId = userData['propietario_id'];

            print('👤 Usuario: $userName');
            print('🔑 Rol: $userRole');
            print('🏠 Propietario ID: $propietarioId');

            // Permitir acceso a propietarios, inquilinos y guardias
            // El rol puede venir como "Propietario", "PROPIETARIO", "Inquilino", "Guardia", etc.
            final roleLower = userRole.toLowerCase();
            if (roleLower.contains('propietario') || 
                roleLower.contains('inquilino') || 
                roleLower.contains('guardia')) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => HomePage(
                    userName: userName,
                    userRole: userRole,
                    accessToken: accessToken,
                    propietarioId: propietarioId,
                  ),
                ),
              );
            } else {
              setState(() {
                _errorMessage = 'Acceso denegado. Solo propietarios, inquilinos y guardias pueden acceder a la aplicación móvil.\nTu rol es: $userRole';
              });
            }
          } else {
            setState(() {
              _errorMessage = 'Error al obtener información del usuario.';
            });
          }
        } else {
          setState(() {
            _errorMessage = 'Error de autenticación. Intenta de nuevo.';
          });
        }
      } catch (e) {
        print('❌ Error de conexión: $e');
        setState(() {
          _errorMessage = 'Hubo un error al conectar con el servidor: $e';
        });
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Imagen de fondo
          Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: NetworkImage(
                  'https://images.unsplash.com/photo-1545324418-cc1a3fa10c00?w=1920',
                ),
                fit: BoxFit.cover,
              ),
            ),
          ),
          // Overlay oscuro
          Container(
            color: Colors.black.withOpacity(0.3),
          ),
          // Contenido del login
          Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Container(
                  constraints: BoxConstraints(maxWidth: 400),
                  padding: EdgeInsets.all(40.0),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.85),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 20,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Logo
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Color(0xFF3B82F6),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            Icons.apartment,
                            size: 50,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 24),
                        // Título
                        Text(
                          'Smart Condominium',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Panel administrativo',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        SizedBox(height: 32),
                        // Campo Usuario
                        TextFormField(
                          controller: _usernameController,
                          decoration: InputDecoration(
                            labelText: 'Usuario',
                            prefixIcon: Icon(Icons.person, color: Color(0xFF3B82F6)),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Color(0xFF3B82F6), width: 2),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingrese un usuario';
                            }
                            return null;
                          },
                        ),
                        SizedBox(height: 20),
                        // Campo Contraseña
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
                            prefixIcon: Icon(Icons.lock, color: Color(0xFF3B82F6)),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                color: Color(0xFF64748B),
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Color(0xFF3B82F6), width: 2),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Por favor ingrese su contraseña';
                            }
                            return null;
                          },
                        ),
                        SizedBox(height: 24),
                        // Mensaje de error
                        if (_errorMessage.isNotEmpty)
                          Container(
                            padding: EdgeInsets.all(12),
                            margin: EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Color(0xFFFCA5A5)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.error_outline, color: Color(0xFFEF4444)),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _errorMessage,
                                    style: TextStyle(
                                      color: Color(0xFFEF4444),
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        // Botón Ingresar
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _login,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF10B981),
                              disabledBackgroundColor: Color(0xFF94A3B8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: _isLoading
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : Text(
                                    'Ingresar',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                        SizedBox(height: 24),
                        // Footer
                        Text(
                          '© 2025 Smart Condominium',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
