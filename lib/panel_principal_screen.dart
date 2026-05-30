import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'admin_profile_screen.dart';
import 'appointments_screen.dart';
import 'user_management_screen.dart';
import 'exercises_screen.dart';
import 'login_screen.dart';

class PanelPrincipalScreen extends StatefulWidget {
  const PanelPrincipalScreen({super.key});

  @override
  State<PanelPrincipalScreen> createState() => _PanelPrincipalScreenState();
}

class _PanelPrincipalScreenState extends State<PanelPrincipalScreen> {
  static const Color purpleDark = Color(0xFF6A398A);
  static const Color purpleMedium = Color(0xFFC7A4DB);
  static const Color purpleLight = Color(0xFFF3E5F5);
  static const Color purpleButton = Color(0xFF8E518D);
  static const Color bgWhite = Color(0xFFFFFFFF);

  late SupabaseClient _supabase;

  // Datos reales
  String _adminName = '';
  String _adminAvatarUrl = '';
  int totalUsers = 0;
  int totalAppointments = 0;
  int totalExercises = 0;
  List<Map<String, dynamic>> newUsers = [];
  List<Map<String, dynamic>> newAppointments = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _supabase = Supabase.instance.client;
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      setState(() => isLoading = true);

      // Perfil del admin
      final adminProfile = await _supabase
          .from('profiles')
          .select('username, avatar_url')
          .eq('id', _supabase.auth.currentUser!.id)
          .single();

      // Total usuarios
      final usersResponse = await _supabase
          .from('profiles')
          .select('id')
          .order('created_at', ascending: false);

      // Últimos 3 usuarios
      final newUsersResponse = await _supabase
          .from('profiles')
          .select('id, username, email, created_at, appointments(id)')
          .order('created_at', ascending: false)
          .limit(3);

      // Total citas
      final appointmentsResponse =
          await _supabase.from('appointments').select('id');

      // Últimas 3 citas
      final newAppointmentsResponse = await _supabase
          .from('appointments')
          .select('id, title, date_time, status, user_id')
          .order('date_time', ascending: false)
          .limit(3);

      // Total ejercicios
      final exercisesResponse = await _supabase.from('exercises').select('id');

      setState(() {
        _adminName = adminProfile['username'] ?? 'Admin';
        _adminAvatarUrl = adminProfile['avatar_url'] ?? '';
        totalUsers = (usersResponse as List).length;
        totalAppointments = (appointmentsResponse as List).length;
        totalExercises = (exercisesResponse as List).length;
        newUsers = (newUsersResponse as List).cast<Map<String, dynamic>>();
        newAppointments =
            (newAppointmentsResponse as List).cast<Map<String, dynamic>>();
        isLoading = false;
      });
    } catch (e) {
      print('Error cargando datos: $e');
      setState(() => isLoading = false);
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pendiente':
        return const Color(0xFFFFB6C1);
      case 'confirmada':
        return const Color(0xFF87CEEB);
      case 'completada':
        return const Color(0xFF90EE90);
      case 'cancelada':
        return const Color(0xFFFFCCCC);
      default:
        return Colors.grey[300]!;
    }
  }

  Future<void> _logout() async {
    try {
      await _supabase.auth.signOut();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Error al cerrar sesión'),
            backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        _loadData();
        return true;
      },
      child: Scaffold(
        backgroundColor: bgWhite,
        body: SafeArea(
          child: Row(
            children: [
              // ================= MENU LATERAL =================
              Container(
                width: 80,
                color: purpleDark,
                child: Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 20.0, bottom: 20.0),
                      child: Text(
                        'Pilatly',
                        style: TextStyle(
                          color: purpleLight,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      width: 55,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(
                        color: purpleMedium.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Column(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.circle_outlined,
                                color: Colors.black, size: 28),
                            onPressed: () {},
                          ),
                          const SizedBox(height: 20),
                          IconButton(
                            icon: const Icon(Icons.accessibility_new,
                                color: Colors.black, size: 28),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const UserManagementScreen(
                                    textDark: purpleDark,
                                    bgLightMenu: purpleLight,
                                    itemCardBg: purpleMedium,
                                    btnPurple: purpleButton,
                                  ),
                                ),
                              ).then((_) => _loadData());
                            },
                          ),
                          const SizedBox(height: 20),
                          IconButton(
                            icon: const Icon(Icons.calendar_month,
                                color: Colors.black, size: 28),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const AppointmentsScreen(
                                    textDark: purpleDark,
                                    bgLightMenu: purpleLight,
                                    itemCardBg: purpleMedium,
                                    btnPurple: purpleButton,
                                    bgSidebar: purpleDark,
                                  ),
                                ),
                              ).then((_) => _loadData());
                            },
                          ),
                          const SizedBox(height: 20),
                          IconButton(
                            icon: const Icon(Icons.directions_walk,
                                color: Colors.black, size: 28),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const ExercisesScreen(
                                    textDark: purpleDark,
                                    bgLightMenu: purpleLight,
                                    itemCardBg: purpleMedium,
                                    btnPurple: purpleButton,
                                  ),
                                ),
                              ).then((_) => _loadData());
                            },
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      decoration: BoxDecoration(
                        color: bgWhite,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.logout, color: Colors.redAccent),
                        onPressed: _logout,
                      ),
                    ),
                    const SizedBox(height: 15),
                    // ===== AVATAR ADMIN =====
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AdminProfileScreen(
                              textDark: purpleDark,
                              btnPurple: purpleButton,
                            ),
                          ),
                        ).then((_) => _loadData());
                      },
                      child: _adminAvatarUrl.isNotEmpty
                          ? CircleAvatar(
                              radius: 22,
                              backgroundImage: NetworkImage(_adminAvatarUrl),
                            )
                          : const Icon(Icons.account_circle,
                              color: purpleLight, size: 45),
                    ),
                    const SizedBox(height: 15),
                  ],
                ),
              ),

              // ================= CONTENIDO PRINCIPAL =================
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ===== SALUDO REAL =====
                        if (isLoading)
                          const SizedBox(height: 28)
                        else
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hola, $_adminName 👋',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black54,
                                ),
                              ),
                              const SizedBox(height: 4),
                            ],
                          ),

                        const Text(
                          'Panel de control',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: purpleDark,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // ===== TARJETAS DE ESTADÍSTICAS =====
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                'Usuarios',
                                isLoading ? '...' : totalUsers.toString(),
                                Icons.people,
                                purpleMedium,
                              ),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: _buildStatCard(
                                'Citas',
                                isLoading
                                    ? '...'
                                    : totalAppointments.toString(),
                                Icons.calendar_today,
                                purpleMedium,
                              ),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: _buildStatCard(
                                'Ejercicios',
                                isLoading ? '...' : totalExercises.toString(),
                                Icons.directions_walk,
                                purpleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 25),

                        // ===== BOTONES ACCESO RÁPIDO =====
                        Row(
                          children: [
                            Expanded(
                              child: _buildMainNavigationButton(
                                  'Citas', purpleMedium, () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const AppointmentsScreen(
                                      textDark: purpleDark,
                                      bgLightMenu: purpleLight,
                                      itemCardBg: purpleMedium,
                                      btnPurple: purpleButton,
                                      bgSidebar: purpleDark,
                                    ),
                                  ),
                                ).then((_) => _loadData());
                              }),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: _buildMainNavigationButton(
                                  'Usuarios', purpleMedium, () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const UserManagementScreen(
                                      textDark: purpleDark,
                                      bgLightMenu: purpleLight,
                                      itemCardBg: purpleMedium,
                                      btnPurple: purpleButton,
                                    ),
                                  ),
                                ).then((_) => _loadData());
                              }),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: _buildMainNavigationButton(
                                  'Ejercicios', purpleMedium, () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const ExercisesScreen(
                                      textDark: purpleDark,
                                      bgLightMenu: purpleLight,
                                      itemCardBg: purpleMedium,
                                      btnPurple: purpleButton,
                                    ),
                                  ),
                                ).then((_) => _loadData());
                              }),
                            ),
                          ],
                        ),
                        const SizedBox(height: 30),

                        // ===== USUARIOS NUEVOS =====
                        const Text(
                          'Usuarios Nuevos:',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: purpleDark),
                        ),
                        const SizedBox(height: 10),
                        if (isLoading)
                          const Center(
                              child: Padding(
                                  padding: EdgeInsets.all(20.0),
                                  child: CircularProgressIndicator()))
                        else if (newUsers.isEmpty)
                          const Center(
                              child: Padding(
                                  padding: EdgeInsets.all(20.0),
                                  child: Text('No hay usuarios registrados',
                                      style: TextStyle(
                                          fontSize: 14, color: Colors.grey))))
                        else ...[
                          _buildTableHeader(
                              ['Avatar', 'Usuario', 'Email', 'Citas', 'Fecha'],
                              purpleMedium),
                          const SizedBox(height: 6),
                          ...List.generate(newUsers.length, (index) {
                            final user = newUsers[index];
                            final appointments =
                                (user['appointments'] as List? ?? []);
                            final bgColor = index % 2 == 0
                                ? purpleLight
                                : const Color(0xFFD7B9D6);
                            return _buildUserItemDynamic(
                              user['username'] ?? 'Sin nombre',
                              user['email'] ?? 'Sin email',
                              appointments.length.toString(),
                              user['created_at'].toString().substring(0, 10),
                              bgColor,
                            );
                          }),
                        ],
                        const SizedBox(height: 30),

                        // ===== CITAS NUEVAS =====
                        const Text(
                          'Citas Nuevas:',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: purpleDark),
                        ),
                        const SizedBox(height: 10),
                        if (isLoading)
                          const Center(
                              child: Padding(
                                  padding: EdgeInsets.all(20.0),
                                  child: CircularProgressIndicator()))
                        else if (newAppointments.isEmpty)
                          const Center(
                              child: Padding(
                                  padding: EdgeInsets.all(20.0),
                                  child: Text('No hay citas registradas',
                                      style: TextStyle(
                                          fontSize: 14, color: Colors.grey))))
                        else ...[
                          _buildTableHeader(
                              ['ID', 'Título', 'Fecha', 'Estado', 'Opciones'],
                              purpleMedium),
                          const SizedBox(height: 6),
                          ...List.generate(newAppointments.length, (index) {
                            final appointment = newAppointments[index];
                            final shortId =
                                appointment['id'].toString().substring(0, 8);
                            final dateStr = appointment['date_time']
                                .toString()
                                .substring(0, 10);
                            final status = appointment['status'] ?? 'pendiente';
                            return _buildCitaItemDynamic(
                              shortId,
                              appointment['title'] ?? 'Sin título',
                              dateStr,
                              status,
                              _getStatusColor(status),
                            );
                          }),
                        ],
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== WIDGETS AUXILIARES ====================

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: purpleDark, size: 28),
          const SizedBox(height: 12),
          Text(title,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87)),
          const SizedBox(height: 8),
          Text(value,
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: purpleDark)),
        ],
      ),
    );
  }

  Widget _buildMainNavigationButton(
      String title, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 65,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Center(
          child: Text(title,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
        ),
      ),
    );
  }

  Widget _buildTableHeader(List<String> titles, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: titles.map((title) {
          return Expanded(
            child: Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: Colors.black),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildUserItemDynamic(
      String name, String email, String activeCitas, String date, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            Expanded(
              flex: 1,
              child: Center(
                child: CircleAvatar(
                  radius: 14,
                  backgroundColor: const Color(0xFFCCCCCC),
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'U',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12),
                  ),
                ),
              ),
            ),
            Expanded(
                flex: 2,
                child: Text(name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 10, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis)),
            Expanded(
                flex: 2,
                child: Text(email,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 9, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis)),
            Expanded(
                flex: 1,
                child: Text(activeCitas,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 10))),
            Expanded(
                flex: 1,
                child: Text(date,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 9))),
          ],
        ),
      ),
    );
  }

  Widget _buildCitaItemDynamic(
      String id, String title, String date, String status, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            Expanded(
                flex: 1,
                child: Text(id,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 9))),
            Expanded(
                flex: 2,
                child: Text(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 10, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis)),
            Expanded(
                flex: 1,
                child: Text(date,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 9))),
            Expanded(
                flex: 1,
                child: Text(status,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 9, fontWeight: FontWeight.w600))),
            const Expanded(
                flex: 1,
                child: Center(
                    child:
                        Icon(Icons.more_vert, color: Colors.black, size: 16))),
          ],
        ),
      ),
    );
  }
}
