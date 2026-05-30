// lib/login_screen.dart
import 'package:flutter/material.dart';
import 'package:pilatly/main.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // IMPORTACIÓN DE SUPABASE
import 'home_screen.dart'; // Tu pantalla para clientes comunes
import 'panel_principal_screen.dart'; // ¡Corregido al nombre real!
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final logoSize = screenWidth > 600 ? 150.0 : 120.0;

    return Scaffold(
      backgroundColor: const Color(0xFFE6E0F3),
      appBar: AppBar(
        backgroundColor: const Color(0xFFC4B5DF),
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8.0),
          decoration: BoxDecoration(
            color: const Color(0xFFE6E0F3),
            borderRadius: BorderRadius.circular(10),
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new,
                color: Color(0xFF5D4877), size: 18),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  // 👇 Cambia "PantallaQueQuiero" por el nombre real de tu archivo/pantalla
                  builder: (context) => const WelcomeScreen(),
                ),
              );
            },
          ),
        ),
        title: const Text(
          'Pilatly',
          style: TextStyle(
            color: Color(0xFF5D4877),
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 30),

              // LOGO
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
                            painter: LoginCurvePainter(),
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
              const SizedBox(height: 30),

              // TÍTULO
              const Text(
                'Iniciar sesión',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF5D4877),
                ),
              ),
              const SizedBox(height: 20),

              // CAJA DE BIENVENIDA
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF5D4877),
                  borderRadius: BorderRadius.circular(35),
                ),
                child: const Text(
                  'Bienvenido/a de vuelta. Continúa tu práctica y conecta con tu cuerpo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // CAMPO: CORREO ELECTRÓNICO
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Correo Electronico:",
                  style: TextStyle(
                      color: Color(0xFF5D4877),
                      fontWeight: FontWeight.w500,
                      fontSize: 15),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFFD3C8E9),
                  hintText: "correoelectronico@gmail.com",
                  hintStyle:
                      const TextStyle(color: Colors.black38, fontSize: 15),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // CAMPO: CONTRASEÑA
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Contraseña:",
                  style: TextStyle(
                      color: Color(0xFF5D4877),
                      fontWeight: FontWeight.w500,
                      fontSize: 15),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFFD3C8E9),
                  hintText: "12345678",
                  hintStyle:
                      const TextStyle(color: Colors.black38, fontSize: 15),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 35),

              // BOTÓN CONTINUAR
              SizedBox(
                width: screenWidth > 600 ? 250 : screenWidth * 0.6,
                height: 54,
                child: ElevatedButton(
                  onPressed: () async {
                    if (_emailController.text.trim().isEmpty ||
                        _passwordController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content:
                                Text('Por favor llena todos los campos ⚠️')),
                      );
                      return;
                    }

                    try {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Verificando credenciales... ⏳'),
                            duration: Duration(seconds: 1)),
                      );

                      // 1. Iniciar sesión en Supabase Auth
                      final response = await Supabase.instance.client.auth
                          .signInWithPassword(
                        email: _emailController.text.trim(),
                        password: _passwordController.text.trim(),
                      );

                      final String? userId = response.user?.id;

                      if (userId != null) {
                        // 2. Traer el rol del usuario desde nuestra tabla 'profiles'
                        final data = await Supabase.instance.client
                            .from('profiles')
                            .select('role')
                            .eq('id', userId)
                            .single();

                        final String role = data['role'] ?? 'user';

                        // 3. Caminos separados según el rol de la base de datos
                        if (role == 'admin') {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('¡Bienvenido Administrador! 🛠️'),
                              backgroundColor: Colors.purple,
                            ),
                          );

                          // REDIRECCIÓN COMPLETAMENTE DETALLADA (Sin 'const' y con los parámetros que pide tu archivo)
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const PanelPrincipalScreen(),
                            ),
                            (route) => false,
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('¡Bienvenido Cliente! 🧘‍♀️'),
                              backgroundColor: Color(0xFF7F6A9E),
                            ),
                          );

                          // REDIRECCIÓN A PANTALLA CLIENTE (HomeScreen)
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const HomeScreen()),
                            (route) => false,
                          );
                        }
                      }
                    } catch (error) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Error: Correo o contraseña incorrectos ❌'),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D4877),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                    elevation: 2,
                  ),
                  child: const Text(
                    'Continuar',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // TEXTO DE REGISTRO
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    '¿No tiene cuenta?',
                    style: TextStyle(
                      color: Color(0xFF5D4877),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const RegisterScreen()),
                      );
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.0),
                      child: Text(
                        'REGISTRATE',
                        style: TextStyle(
                          color: Color(0xFF5D4877),
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          decoration: TextDecoration.underline,
                          decorationThickness: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginCurvePainter extends CustomPainter {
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
