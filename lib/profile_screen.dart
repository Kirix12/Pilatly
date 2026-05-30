import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'edit_profile_screen.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  String _username = '';
  String _email = '';
  String _avatarUrl = '';
  String _phone = '';
  String _experienceLevel = '';
  String _birthDate = '';
  String _role = 'user';
  bool _notificationsEnabled = true;

  int _totalClases = 0;
  int _mesesRegistrado = 0;
  int _totalFavoritos = 0;

  bool _isLoading = true;
  bool _savingNotification = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      setState(() => _isLoading = true);

      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      final profile = await _supabase
          .from('profiles')
          .select(
              'username, email, role, avatar_url, phone, experience_level, birth_date, created_at, notifications_enabled')
          .eq('id', userId)
          .single();

      final citasResponse = await _supabase
          .from('appointments')
          .select('id')
          .eq('user_id', userId)
          .eq('status', 'completada');

      final favoritosResponse = await _supabase
          .from('exercise_favorites')
          .select('id')
          .eq('user_id', userId);

      final createdAt = DateTime.parse(profile['created_at']);
      final now = DateTime.now();
      final meses =
          (now.year - createdAt.year) * 12 + (now.month - createdAt.month);

      setState(() {
        _username = profile['username'] ?? '';
        _email = profile['email'] ?? '';
        _avatarUrl = profile['avatar_url'] ?? '';
        _phone = profile['phone'] ?? '';
        _experienceLevel = profile['experience_level'] ?? '';
        _birthDate = profile['birth_date'] != null
            ? _formatBirthDate(profile['birth_date'])
            : '';
        _role = profile['role'] ?? 'user';
        _notificationsEnabled = profile['notifications_enabled'] ?? true;
        _totalClases = (citasResponse as List).length;
        _totalFavoritos = (favoritosResponse as List).length;
        _mesesRegistrado = meses < 1 ? 1 : meses;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnack('Error al cargar perfil: $e', isError: true);
    }
  }

  // ==================== TOGGLE NOTIFICACIONES ====================
  Future<void> _toggleNotifications(bool value) async {
    if (_savingNotification) return;

    // Optimistic update
    setState(() {
      _notificationsEnabled = value;
      _savingNotification = true;
    });

    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      await _supabase
          .from('profiles')
          .update({'notifications_enabled': value}).eq('id', userId);
    } catch (e) {
      // Revertir si falla
      setState(() => _notificationsEnabled = !value);
      _showSnack('Error al guardar preferencia', isError: true);
    } finally {
      setState(() => _savingNotification = false);
    }
  }

  // ==================== CAMBIAR CONTRASEÑA ====================
  Future<void> _sendPasswordReset() async {
    try {
      final email = _supabase.auth.currentUser?.email;
      if (email == null) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );

      await _supabase.auth.resetPasswordForEmail(email);

      if (!mounted) return;
      Navigator.pop(context); // cerrar loading

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.mark_email_read_rounded,
                  color: Color(0xFF9075E3), size: 24),
              SizedBox(width: 10),
              Text('Correo enviado',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
            ],
          ),
          content: Text(
            'Enviamos un enlace para cambiar tu contraseña a:\n\n$email',
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF9075E3),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Entendido',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showSnack('Error al enviar correo: $e', isError: true);
    }
  }

  // ==================== ABRIR WHATSAPP SOPORTE ====================
  Future<void> _openWhatsApp({required bool isHelp}) async {
    final message = isHelp
        ? Uri.encodeComponent(
            '¡Hola! Tengo una pregunta sobre la app de Pilatly.')
        : Uri.encodeComponent('¡Hola! Necesito ayuda con la app de Pilatly.');

    final whatsappUrl = Uri.parse('https://wa.me/529984876983?text=$message');
    final whatsappApp =
        Uri.parse('whatsapp://send?phone=529984876983&text=$message');

    if (await canLaunchUrl(whatsappApp)) {
      await launchUrl(whatsappApp);
    } else if (await canLaunchUrl(whatsappUrl)) {
      await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
    } else {
      _showSnack('No se pudo abrir WhatsApp', isError: true);
    }
  }

  String _formatBirthDate(String raw) {
    try {
      final dt = DateTime.parse(raw);
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    } catch (_) {
      return raw;
    }
  }

  Future<void> _logout() async {
    // Confirmación antes de cerrar sesión
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cerrar sesión',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('¿Estás segura que deseas cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD90429),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cerrar sesión',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _supabase.auth.signOut();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      _showSnack('Error al cerrar sesión: $e', isError: true);
    }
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
      backgroundColor: Colors.white,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ==================== CABECERA ====================
                  Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE6E0F3),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(32),
                        bottomRight: Radius.circular(32),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24.0, vertical: 24.0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            // Avatar
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                image: _avatarUrl.isNotEmpty
                                    ? DecorationImage(
                                        image: NetworkImage(_avatarUrl),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                              ),
                              child: _avatarUrl.isEmpty
                                  ? const Icon(Icons.person_rounded,
                                      color: Color(0xFFA28DBF), size: 38)
                                  : null,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _username.isNotEmpty
                                        ? _username
                                        : 'Sin nombre',
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFB52375),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _email,
                                    style: const TextStyle(
                                        fontSize: 13, color: Color(0xFFB52375)),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  // Badge de rol si es admin
                                  if (_role == 'admin') ...[
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF9075E3),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text('Administrador',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const EditProfileScreen(),
                                  ),
                                );
                                _loadProfile();
                              },
                              icon: const Icon(Icons.edit_note_rounded,
                                  color: Color(0xFFB52375), size: 28),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Estadísticas
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildProfileStat(_totalClases.toString(), 'Clases',
                                Icons.calendar_today_rounded),
                            _buildProfileStat(_mesesRegistrado.toString(),
                                'Meses', Icons.hourglass_empty_rounded),
                            _buildProfileStat(_totalFavoritos.toString(),
                                'Favoritos', Icons.favorite_rounded),
                            _buildProfileStat(
                              _experienceLevel.isNotEmpty
                                  ? _experienceLevel.substring(0, 3)
                                  : '---',
                              'Nivel',
                              Icons.trending_up_rounded,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // ==================== CUERPO ====================
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _loadProfile,
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 16),
                        children: [
                          // ===== INFORMACIÓN PERSONAL =====
                          _buildSectionTitle('Información Personal'),
                          _buildMenuCard([
                            _buildInfoItem(
                              Icons.email_outlined,
                              'Correo electrónico',
                              _email.isNotEmpty
                                  ? _email
                                  : 'Toca editar para agregar',
                            ),
                            _buildDivider(),
                            _buildInfoItem(
                              Icons.phone_android_outlined,
                              'Teléfono',
                              _phone.isNotEmpty
                                  ? _phone
                                  : 'Toca editar para agregar',
                            ),
                            _buildDivider(),
                            _buildInfoItem(
                              Icons.cake_outlined,
                              'Fecha de nacimiento',
                              _birthDate.isNotEmpty
                                  ? _birthDate
                                  : 'Toca editar para agregar',
                            ),
                            _buildDivider(),
                            _buildInfoItem(
                              Icons.trending_up_rounded,
                              'Nivel de experiencia',
                              _experienceLevel.isNotEmpty
                                  ? _experienceLevel
                                  : 'Toca editar para agregar',
                            ),
                          ]),

                          const SizedBox(height: 18),

                          // ===== CONFIGURACIÓN =====
                          _buildSectionTitle('Configuración'),
                          _buildMenuCard([
                            _buildMenuSwitch(
                              Icons.notifications_none_rounded,
                              'Notificaciones',
                              _notificationsEnabled
                                  ? 'Recordatorios activados'
                                  : 'Recordatorios desactivados',
                              _notificationsEnabled,
                              _toggleNotifications,
                              loading: _savingNotification,
                            ),
                            _buildDivider(),
                            _buildMenuButton(
                              Icons.lock_outline_rounded,
                              'Cambiar contraseña',
                              'Te enviaremos un enlace por correo',
                              _sendPasswordReset,
                            ),
                          ]),

                          const SizedBox(height: 18),

                          // ===== SOPORTE =====
                          _buildSectionTitle('Soporte'),
                          _buildMenuCard([
                            _buildMenuButton(
                              Icons.help_outline_rounded,
                              'Centro de ayuda',
                              'Preguntas frecuentes por WhatsApp',
                              () => _openWhatsApp(isHelp: true),
                            ),
                            _buildDivider(),
                            _buildMenuButton(
                              Icons.chat_bubble_outline_rounded,
                              'Contactar soporte',
                              'Enviar mensaje por WhatsApp',
                              () => _openWhatsApp(isHelp: false),
                            ),
                          ]),

                          const SizedBox(height: 24),

                          // ===== CERRAR SESIÓN =====
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              onPressed: _logout,
                              icon: const Icon(Icons.logout_rounded,
                                  color: Colors.white, size: 20),
                              label: const Text(
                                'Cerrar Sesión',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD90429),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16)),
                                elevation: 0,
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),
                          const Center(
                            child: Text(
                              'Pilatly v1.0.0 - Tu práctica de Pilates',
                              style: TextStyle(
                                  color: Colors.black26, fontSize: 11),
                            ),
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

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(title,
          style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFFFA6B8E))),
    );
  }

  Widget _buildMenuCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF2EBF7), width: 1.2),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(children: children),
    );
  }

  // Solo muestra info, sin flecha ni onTap
  Widget _buildInfoItem(IconData icon, String title, String subtitle) {
    final isEmpty = subtitle == 'Toca editar para agregar';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
                color: Color(0xFFF2EBF7), shape: BoxShape.circle),
            child: Icon(icon, size: 20, color: const Color(0xFF9075E3)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2B2D42))),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: isEmpty ? const Color(0xFFCD64C5) : Colors.black38,
                    fontStyle: isEmpty ? FontStyle.italic : FontStyle.normal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Con flecha y acción
  Widget _buildMenuButton(
      IconData icon, String title, String subtitle, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                  color: Color(0xFFF2EBF7), shape: BoxShape.circle),
              child: Icon(icon, size: 20, color: const Color(0xFF9075E3)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2B2D42))),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style:
                          const TextStyle(fontSize: 12, color: Colors.black38)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: Color(0xFF9075E3)),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuSwitch(
    IconData icon,
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged, {
    bool loading = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
                color: Color(0xFFF2EBF7), shape: BoxShape.circle),
            child: Icon(icon, size: 20, color: const Color(0xFF9075E3)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2B2D42))),
                const SizedBox(height: 2),
                Text(subtitle,
                    style:
                        const TextStyle(fontSize: 12, color: Colors.black38)),
              ],
            ),
          ),
          // Muestra spinner mientras guarda
          loading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Color(0xFF9075E3)),
                )
              : Switch(
                  value: value,
                  onChanged: onChanged,
                  activeColor: Colors.white,
                  activeTrackColor: const Color(0xFF9075E3),
                ),
        ],
      ),
    );
  }

  Widget _buildProfileStat(String value, String label, IconData icon) {
    return Container(
      width: 74,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 4,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFFB52375), size: 16),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFB52375))),
          Text(label,
              style: const TextStyle(fontSize: 10, color: Color(0xFFB52375))),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(
        height: 1, thickness: 1, color: Color(0xFFF8F5FB), indent: 56);
  }
}
