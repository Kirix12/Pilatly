import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // Importamos el paquete de Supabase
// Enlazamos con tus archivos de Login y Registro
import 'login_screen.dart';
import 'register_screen.dart';

void main() async {
  // 1. Le avisamos a Flutter que prepare los motores antes de conectar Supabase
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Conectamos la app con tu servidor en la nube (El enchufe central)
  await Supabase.initialize(
    url: 'https://mrpaykbpgjtkmdvsnuvz.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1ycGF5a2JwZ2p0a21kdnNudXZ6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzkzODAzMzYsImV4cCI6MjA5NDk1NjMzNn0.NJ2QYbuYJkqy4eQVzomJmgQJdek8SqfZ60bQi41YY44',
  );

  // 3. Lanzamos tu aplicación de forma normal
  runApp(const PilatesApp());
}

class PilatesApp extends StatelessWidget {
  const PilatesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pilatly',
      debugShowCheckedModeBanner: false, // Quita la banda roja de Debug
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        scaffoldBackgroundColor: const Color(0xFFE6E0F3), // Tu lila claro base
      ),
      home: const WelcomeScreen(),
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    print("--- ¡EL CÓDIGO SE ESTÁ EJECUTANDO! ---");
    final screenWidth = MediaQuery.of(context).size.width;
    final logoSize = screenWidth > 600 ? 150.0 : 120.0;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Logo de Pilately
              Center(
                child: Container(
                  width: logoSize,
                  height: logoSize,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD3C8E9),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          top: logoSize * 0.3,
                          left: logoSize * 0.3,
                          child: Container(
                            width: logoSize * 0.15,
                            height: logoSize * 0.15,
                            decoration: const BoxDecoration(
                              color: Color(0xFF5D4877),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: logoSize * 0.25,
                          child: CustomPaint(
                            size: Size(logoSize * 0.6, logoSize * 0.2),
                            painter:
                                WelcomeScreenCurvePainter(), // NOMBRE CORREGIDO AQUÍ
                          ),
                        ),
                        Positioned(
                          bottom: logoSize * 0.15,
                          child: Container(
                            width: logoSize * 0.5,
                            height: logoSize * 0.1,
                            decoration: BoxDecoration(
                              color: const Color(0xFF5D4877),
                              borderRadius: BorderRadius.all(
                                  Radius.circular(logoSize * 0.05)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 60),

              // Título de la App
              const Text(
                'Pilatly',
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF5D4877),
                ),
              ),
              const Spacer(),

              // BOTÓN: INICIAR SESIÓN (Navegación al Login)
              SizedBox(
                width: double.infinity,
                height: 60,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const LoginScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7F6A9E),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: const Text(
                      'INICIAR SESIÓN',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // BOTÓN: REGISTRARSE
              SizedBox(
                width: double.infinity,
                height: 60,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const RegisterScreen()),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFA28DBF),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: const Text(
                      'REGISTRARSE',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class WelcomeScreenCurvePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    var paint = Paint()
      ..color = const Color(0xFF5D4877)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;

    var path = Path();
    path.moveTo(0, size.height * 0.8);
    path.quadraticBezierTo(size.width * 0.2, size.height * 0.2,
        size.width * 0.5, size.height * 0.5);
    path.quadraticBezierTo(
        size.width * 0.8, size.height * 0.8, size.width, size.height * 0.2);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
