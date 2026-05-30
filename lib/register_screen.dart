import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // 1. IMPORTACIÓN OFICIAL DE SUPABASE

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // CREAMOS LOS CONTROLADORES PARA CADA CAMPO
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  // Liberamos la memoria al cerrar la pantalla
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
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
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: const Text(
          'Pilatly',
          style: TextStyle(
              color: Color(0xFF5D4877),
              fontWeight: FontWeight.bold,
              fontSize: 24),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28.0),
          child: Column(
            children: [
              const SizedBox(height: 30),
              // LOGO CONSISTENTE
              Center(
                child: Container(
                  width: logoSize,
                  height: logoSize,
                  decoration: const BoxDecoration(
                      color: Color(0xFFD3C8E9), shape: BoxShape.circle),
                  child: Center(
                    child: Icon(Icons.person_add_alt_1,
                        size: logoSize * 0.4, color: const Color(0xFF5D4877)),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Crear cuenta',
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF5D4877)),
              ),
              const SizedBox(height: 30),

              // CAMPO: CORREO
              _buildLabel("Correo Electrónico:"),
              _buildTextField(
                  "correoelectronico@gmail.com", false, _emailController),
              const SizedBox(height: 20),

              // CAMPO: CONTRASEÑA
              _buildLabel("Contraseña:"),
              _buildTextField("12345678", true, _passwordController),
              const SizedBox(height: 20),

              // CAMPO: CONFIRMAR CONTRASEÑA
              _buildLabel("Confirmar contraseña:"),
              _buildTextField("12345678", true, _confirmPasswordController),
              const SizedBox(height: 40),

              // BOTÓN CONTINUAR (CONECTADO A LA TABLA PROFILES)
              SizedBox(
                width: screenWidth > 600 ? 250 : screenWidth * 0.6,
                height: 54,
                child: ElevatedButton(
                  onPressed: () async {
                    // Validamos que ningún campo esté vacío
                    if (_emailController.text.trim().isEmpty ||
                        _passwordController.text.trim().isEmpty ||
                        _confirmPasswordController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content:
                                Text('Por favor llena todos los campos ⚠️')),
                      );
                      return;
                    }

                    // Validamos primero que las contraseñas coincidan localmente
                    if (_passwordController.text !=
                        _confirmPasswordController.text) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Las contraseñas no coinciden ❌'),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                      return;
                    }

                    try {
                      // Indicador rápido de carga
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Creando cuenta en Supabase... ⏳'),
                            duration: Duration(seconds: 1)),
                      );

                      // 1. Crear el usuario en el sistema de Autenticación integrado
                      final response =
                          await Supabase.instance.client.auth.signUp(
                        email: _emailController.text.trim(),
                        password: _passwordController.text.trim(),
                      );

                      final String? userId = response.user?.id;

                      // 2. Si el usuario se generó con éxito, guardamos su rol en la tabla 'profiles'
                      if (userId != null) {
                        await Supabase.instance.client.from('profiles').insert({
                          'id':
                              userId, // Vincula directamente con el búnker de auth
                          'email': _emailController.text.trim(),
                          'role': 'user', // Rol por defecto: Cliente normal
                        });

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                '¡Cuenta creada con éxito! Inicia sesión para continuar 🌟'),
                            backgroundColor: Colors.green,
                          ),
                        );

                        // Te manda de regreso a LoginScreen de inmediato
                        Navigator.pop(context);
                      }
                    } catch (error) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content:
                              Text('Error al registrar: ${error.toString()}'),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D4877),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25)),
                  ),
                  child: const Text('Continuar',
                      style: TextStyle(fontSize: 18, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 24),

              // TEXTO INTERACTIVO DE REDIRECCIÓN AL LOGIN
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    '¿Ya tiene cuenta?',
                    style: TextStyle(
                      color: Color(0xFF5D4877),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.0),
                      child: Text(
                        'INICIA SESIÓN',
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

  Widget _buildLabel(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
            color: Color(0xFF5D4877),
            fontWeight: FontWeight.w500,
            fontSize: 15),
      ),
    );
  }

  Widget _buildTextField(
      String hint, bool isPassword, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: TextField(
        controller: controller,
        obscureText: isPassword,
        decoration: InputDecoration(
          filled: true,
          fillColor: const Color(0xFFD3C8E9),
          hintText: hint,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(25),
              borderSide: BorderSide.none),
        ),
      ),
    );
  }
}
