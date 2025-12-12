import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'pages/login_page.dart';  // Importa el LoginPage

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 🔹 Carga las variables del archivo .env con manejo de errores
  try {
    await dotenv.load(fileName: ".env");
    
    // 🔹 NO inicializamos Stripe SDK ya que usamos la API REST del backend
    // Esto evita los overlays de debug de Stripe en la UI
    debugPrint('✅ Variables de entorno cargadas');
    debugPrint('🌐 BASE_URL: ${dotenv.env['BASE_URL']}');
    debugPrint('🔑 STRIPE_KEY presente: ${dotenv.env['STRIPE_PUBLISHABLE_KEY'] != null}');
  } catch (e) {
    debugPrint("❌ Error cargando .env: $e");
    // Continuar sin .env, usar valores por defecto
  }
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Condominio Login',
      debugShowCheckedModeBanner: false,  // Ocultar banner de debug
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: LoginPage(),  // Usa LoginPage como la pantalla inicial
    );
  }
}
