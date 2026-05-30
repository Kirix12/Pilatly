import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  String _avatarUrl = '';
  String _role = 'user';
  String _experienceLevel = 'Principiante';
  DateTime? _birthDate;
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
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      setState(() => _isLoading = true);

      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      final profile = await _supabase
          .from('profiles')
          .select(
              'username, email, age, role, avatar_url, phone, experience_level, birth_date')
          .eq('id', userId)
          .single();

      setState(() {
        _nameController.text = profile['username'] ?? '';
        _emailController.text = profile['email'] ?? '';
        _ageController.text = profile['age']?.toString() ?? '';
        _phoneController.text = profile['phone'] ?? '';
        _role = profile['role'] ?? 'user';
        _avatarUrl = profile['avatar_url'] ?? '';
        _experienceLevel = profile['experience_level'] ?? 'Principiante';
        _birthDate = profile['birth_date'] != null
            ? DateTime.tryParse(profile['birth_date'])
            : null;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnack('Error al cargar perfil: $e', isError: true);
    }
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();

    if (name.isEmpty || email.isEmpty) {
      _showSnack('El nombre y el correo son obligatorios', isError: true);
      return;
    }

    try {
      setState(() => _isSaving = true);

      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      await _supabase.from('profiles').update({
        'username': name,
        'email': email,
        'age': _ageController.text.isNotEmpty
            ? int.tryParse(_ageController.text.trim())
            : null,
        'phone': _phoneController.text.trim().isNotEmpty
            ? _phoneController.text.trim()
            : null,
        'experience_level': _experienceLevel,
        'birth_date': _birthDate?.toIso8601String().substring(0, 10),
      }).eq('id', userId);

      _showSnack('Perfil actualizado con éxito ✓');
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showSnack('Error al guardar: $e', isError: true);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  // ===== SELECTOR DE FECHA =====
  Future<void> _pickBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(1995),
      firstDate: DateTime(1940),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFCD64C5),
              onPrimary: Colors.white,
              onSurface: Color(0xFF53114A),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  String get _birthDateDisplay {
    if (_birthDate == null) return 'Seleccionar fecha';
    return '${_birthDate!.day.toString().padLeft(2, '0')}/'
        '${_birthDate!.month.toString().padLeft(2, '0')}/'
        '${_birthDate!.year}';
  }

  String get _avatarInitial {
    final name = _nameController.text;
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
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
      backgroundColor: const Color(0xFFF8F5FB),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // ==================== CABECERA ====================
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 110,
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFFCD64C5), Color(0xFF9075E3)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12.0),
                          child: Row(
                            children: [
                              IconButton(
                                icon: const Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    color: Colors.white,
                                    size: 20),
                                onPressed: () => Navigator.pop(context),
                              ),
                              const Text(
                                'Editar Perfil',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // ===== AVATAR =====
                      Positioned(
                        top: 55,
                        child: Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4)),
                                ],
                                image: _avatarUrl.isNotEmpty
                                    ? DecorationImage(
                                        image: NetworkImage(_avatarUrl),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                              ),
                              child: _avatarUrl.isEmpty
                                  ? Center(
                                      child: Text(
                                        _avatarInitial,
                                        style: const TextStyle(
                                            fontSize: 44,
                                            color: Color(0xFF9075E3),
                                            fontWeight: FontWeight.w300),
                                      ),
                                    )
                                  : null,
                            ),
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                  color: Color(0xFFCD64C5),
                                  shape: BoxShape.circle),
                              child: const Icon(Icons.camera_alt_rounded,
                                  color: Colors.white, size: 18),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 60),

                  // ==================== FORMULARIO ====================
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ===== CARD 1: INFORMACIÓN PERSONAL =====
                          _buildFormCard(
                            title: 'Información Personal',
                            children: [
                              _buildInputField(
                                'Nombre de usuario',
                                _nameController,
                                icon: Icons.person_outline_rounded,
                              ),
                              _buildInputField(
                                'Correo electrónico',
                                _emailController,
                                icon: Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress,
                              ),
                              _buildInputField(
                                'Teléfono',
                                _phoneController,
                                icon: Icons.phone_android_outlined,
                                keyboardType: TextInputType.phone,
                              ),
                              _buildInputField(
                                'Edad',
                                _ageController,
                                icon: Icons.cake_outlined,
                                keyboardType: TextInputType.number,
                              ),
                              // ===== FECHA DE NACIMIENTO =====
                              _buildDateField(),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // ===== CARD 2: PRÁCTICA =====
                          _buildFormCard(
                            title: 'Información de Práctica',
                            children: [
                              _buildDropdownField(),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // ===== CARD 3: ROL (solo lectura) =====
                          _buildFormCard(
                            title: 'Tipo de cuenta',
                            children: [
                              _buildReadOnlyField(
                                'Rol',
                                _role[0].toUpperCase() + _role.substring(1),
                                Icons.verified_user_outlined,
                              ),
                            ],
                          ),

                          const SizedBox(height: 32),

                          // ===== BOTONES =====
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _isSaving
                                      ? null
                                      : () => Navigator.pop(context),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                        color: Color(0xFFCD64C5), width: 1.5),
                                    fixedSize: const Size.fromHeight(48),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(14)),
                                  ),
                                  child: const Text('Cancelar',
                                      style: TextStyle(
                                          color: Color(0xFFCD64C5),
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold)),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: _isSaving ? null : _saveProfile,
                                  icon: _isSaving
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2),
                                        )
                                      : const Icon(Icons.save_rounded,
                                          color: Colors.white, size: 18),
                                  label: Text(
                                    _isSaving ? 'Guardando...' : 'Guardar',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFCD64C5),
                                    fixedSize: const Size.fromHeight(48),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(14)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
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

  Widget _buildFormCard(
      {required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF2EBF7), width: 1.2),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.01),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF53114A))),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInputField(
    String label,
    TextEditingController controller, {
    IconData? icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF53114A))),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            style: const TextStyle(color: Color(0xFFB52375), fontSize: 15),
            decoration: InputDecoration(
              prefixIcon: icon != null
                  ? Icon(icon, color: const Color(0xFFCD64C5), size: 20)
                  : null,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              filled: true,
              fillColor: Colors.white,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFFF2EBF7), width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFFCD64C5), width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Fecha de nacimiento',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF53114A))),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: _pickBirthDate,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF2EBF7), width: 1.5),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      color: Color(0xFFCD64C5), size: 20),
                  const SizedBox(width: 12),
                  Text(
                    _birthDateDisplay,
                    style: TextStyle(
                      color: _birthDate != null
                          ? const Color(0xFFB52375)
                          : Colors.black38,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Nivel de experiencia',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF53114A))),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFF2EBF7), width: 1.5),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _experienceLevel,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded,
                  color: Color(0xFFB52375)),
              style: const TextStyle(color: Color(0xFFB52375), fontSize: 15),
              onChanged: (val) => setState(() => _experienceLevel = val!),
              items: ['Principiante', 'Intermedio', 'Avanzado']
                  .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReadOnlyField(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF53114A))),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F5FB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFF2EBF7), width: 1.5),
          ),
          child: Row(
            children: [
              Icon(icon, color: const Color(0xFFCD64C5), size: 20),
              const SizedBox(width: 12),
              Text(value,
                  style: const TextStyle(
                      color: Color(0xFFB52375),
                      fontSize: 15,
                      fontWeight: FontWeight.w500)),
              const Spacer(),
              const Icon(Icons.lock_outline_rounded,
                  color: Colors.black26, size: 16),
            ],
          ),
        ),
      ],
    );
  }
}
