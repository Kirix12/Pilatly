import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'panel_principal_screen.dart';

class AdminProfileScreen extends StatefulWidget {
  final Color textDark;
  final Color btnPurple;

  const AdminProfileScreen({
    super.key,
    required this.textDark,
    required this.btnPurple,
  });

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();

  String _role = '';
  String _avatarUrl = '';
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  // ==================== CARGAR PERFIL ====================
  Future<void> _loadProfile() async {
    try {
      setState(() => _isLoading = true);

      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      final response = await _supabase
          .from('profiles')
          .select('username, email, age, role, avatar_url')
          .eq('id', userId)
          .single();

      setState(() {
        _nameController.text = response['username'] ?? '';
        _emailController.text = response['email'] ?? '';
        _ageController.text = response['age']?.toString() ?? '';
        _role = response['role'] ?? 'user';
        _avatarUrl = response['avatar_url'] ?? '';
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnack('Error al cargar el perfil: $e', isError: true);
    }
  }

  // ==================== GUARDAR CAMBIOS ====================
  Future<void> _saveProfile() async {
    try {
      setState(() => _isSaving = true);

      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      final ageValue = int.tryParse(_ageController.text.trim());

      await _supabase.from('profiles').update({
        'username': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'age': ageValue,
      }).eq('id', userId);

      _showSnack('Cambios guardados con éxito');
    } catch (e) {
      _showSnack('Error al guardar: $e', isError: true);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Row(
          children: [
            // ================= MENU LATERAL =================
            Container(
              width: 80,
              color: widget.textDark,
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'Pilatly',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8)),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.black),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),

            // ================= CONTENIDO =================
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          Text(
                            'MI PERFIL',
                            style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: widget.textDark),
                          ),
                          const SizedBox(height: 20),

                          // ===== AVATAR =====
                          Stack(
                            children: [
                              Container(
                                width: 110,
                                height: 110,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD1D1D1),
                                  shape: BoxShape.circle,
                                  image: _avatarUrl.isNotEmpty
                                      ? DecorationImage(
                                          image: NetworkImage(_avatarUrl),
                                          fit: BoxFit.cover,
                                        )
                                      : null,
                                ),
                                child: _avatarUrl.isEmpty
                                    ? const Icon(Icons.person,
                                        size: 60, color: Colors.white)
                                    : null,
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: CircleAvatar(
                                  backgroundColor: widget.btnPurple,
                                  child: const Icon(Icons.camera_alt,
                                      color: Colors.white, size: 18),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 30),

                          _buildEditableField(
                              'Nombre de usuario:', _nameController),
                          _buildEditableField(
                              'Correo Electrónico:', _emailController),

                          Row(
                            children: [
                              Expanded(
                                child: _buildEditableField(
                                    'Edad:', _ageController,
                                    keyboardType: TextInputType.number),
                              ),
                              const SizedBox(width: 15),
                              Expanded(
                                child: _buildFieldFixed(
                                    'Tipo de usuario:',
                                    _role[0].toUpperCase() +
                                        _role.substring(1)),
                              ),
                            ],
                          ),

                          const SizedBox(height: 30),

                          // ===== GUARDAR =====
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: widget.btnPurple,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20)),
                              ),
                              onPressed: _isSaving ? null : _saveProfile,
                              child: _isSaving
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                          color: Colors.white, strokeWidth: 2),
                                    )
                                  : const Text(
                                      'GUARDAR CAMBIOS',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold),
                                    ),
                            ),
                          ),

                          const SizedBox(height: 15),

                          // ===== VOLVER AL PANEL =====
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                    color: widget.btnPurple, width: 2),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20)),
                              ),
                              onPressed: () {
                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) =>
                                          const PanelPrincipalScreen()),
                                  (route) => false,
                                );
                              },
                              child: Text(
                                'VOLVER AL PANEL',
                                style: TextStyle(
                                    color: widget.btnPurple,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== WIDGETS ====================

  Widget _buildEditableField(
    String label,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 5),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFF9B729A),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              suffixIcon: const Icon(Icons.edit, color: Colors.white, size: 18),
            ),
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldFixed(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 5),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(20)),
          child:
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
