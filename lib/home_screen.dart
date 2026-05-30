import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'booking_screen.dart';
import 'videos_screen.dart';
import 'profile_screen.dart';
import 'favorites_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomeContent(
        onNavigateToBooking: () => setState(() => _currentIndex = 1),
        onNavigateToVideos: () => setState(() => _currentIndex = 2),
        onNavigateToProfile: () => setState(() => _currentIndex = 3),
      ),
      const BookingScreen(),
      const VideosScreen(),
      const ProfileScreen(),
    ];

    Color activeColor =
        _currentIndex == 2 ? const Color(0xFFFA6B8E) : const Color(0xFF9075E3);

    return Scaffold(
      backgroundColor: Colors.white,
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: activeColor,
        unselectedItemColor: Colors.black38,
        showUnselectedLabels: true,
        selectedLabelStyle:
            const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_filled), label: 'Inicio'),
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today_outlined), label: 'Reservar'),
          BottomNavigationBarItem(
              icon: Icon(Icons.play_circle_outline), label: 'Clases'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline), label: 'Perfil'),
        ],
      ),
    );
  }
}

class HomeContent extends StatefulWidget {
  final VoidCallback onNavigateToBooking;
  final VoidCallback onNavigateToVideos;
  final VoidCallback onNavigateToProfile;

  const HomeContent({
    super.key,
    required this.onNavigateToBooking,
    required this.onNavigateToVideos,
    required this.onNavigateToProfile,
  });

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  final SupabaseClient _supabase = Supabase.instance.client;

  String _username = '';
  String _experienceLevel = '';
  String _avatarUrl = '';
  int _totalCitas = 0;
  int _totalFavoritos = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    try {
      setState(() => _isLoading = true);

      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      final profile = await _supabase
          .from('profiles')
          .select('username, experience_level, avatar_url')
          .eq('id', userId)
          .single();

      // Citas (no canceladas)
      final citas = await _supabase
          .from('appointments')
          .select('id')
          .eq('user_id', userId)
          .neq('status', 'cancelada');

      final favoritos = await _supabase
          .from('exercise_favorites')
          .select('id')
          .eq('user_id', userId);

      setState(() {
        _username = profile['username'] ?? '';
        _experienceLevel = profile['experience_level'] ?? '';
        _avatarUrl = profile['avatar_url'] ?? '';
        _totalCitas = (citas as List).length;
        _totalFavoritos = (favoritos as List).length;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _openFavorites() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FavoritesScreen()),
    ).then((_) => _loadHomeData()); // Recarga al volver por si cambió algo
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _loadHomeData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ==================== CABECERA ====================
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Color(0xFFE6E0F3),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                    horizontal: 24.0, vertical: 28.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Pilatly',
                                style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFB52375))),
                            SizedBox(height: 4),
                            Text('Bienvenida de nuevo',
                                style: TextStyle(
                                    fontSize: 14, color: Color(0xFFB52375))),
                          ],
                        ),
                        InkWell(
                          onTap: widget.onNavigateToProfile,
                          borderRadius: BorderRadius.circular(25),
                          child: Container(
                            width: 50,
                            height: 50,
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
                                ? Center(
                                    child: Text(
                                      _username.isNotEmpty
                                          ? _username[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFFA28DBF)),
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    _isLoading
                        ? const SizedBox(
                            height: 32,
                            child: LinearProgressIndicator(
                              color: Color(0xFFB52375),
                              backgroundColor: Color(0xFFE2CBE7),
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _username.isNotEmpty ? _username : 'Bienvenida',
                                style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFB52375)),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _experienceLevel.isNotEmpty
                                    ? 'Nivel: $_experienceLevel'
                                    : 'Completa tu perfil',
                                style: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFFB52375),
                                    fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),

                    const SizedBox(height: 24),

                    // Stats
                    _isLoading
                        ? const SizedBox(height: 80)
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildStatCard(
                                _totalCitas.toString(),
                                'Citas',
                                Icons.calendar_today_rounded,
                                widget.onNavigateToBooking,
                              ),
                              // Favoritos abre la pantalla
                              _buildStatCard(
                                _totalFavoritos.toString(),
                                'Favoritos',
                                Icons.favorite_rounded,
                                _openFavorites,
                                color: const Color(0xFFFA6B8E),
                              ),
                            ],
                          ),
                  ],
                ),
              ),

              // ==================== ACCIONES ====================
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('¿Qué quieres hacer hoy?',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFB52375))),
                    const SizedBox(height: 20),

                    _buildMenuCard(
                      title: 'Reservar Citas',
                      subtitle: 'Agenda tus clases presenciales',
                      icon: Icons.calendar_month_rounded,
                      backgroundColor: const Color(0xFF9075E3),
                      onTap: widget.onNavigateToBooking,
                    ),
                    const SizedBox(height: 16),

                    _buildMenuCard(
                      title: 'Clases en Casa',
                      subtitle: 'Videos para practicar en casa',
                      icon: Icons.videocam_rounded,
                      backgroundColor: const Color(0xFFFA6B8E),
                      onTap: widget.onNavigateToVideos,
                    ),
                    const SizedBox(height: 16),

                    // Card de Mis Favoritos
                    _buildMenuCard(
                      title: 'Mis Favoritos',
                      subtitle: 'Tus ejercicios guardados',
                      icon: Icons.favorite_rounded,
                      backgroundColor: const Color(0xFFD6476C),
                      onTap: _openFavorites,
                    ),
                    const SizedBox(height: 16),

                    InkWell(
                      onTap: widget.onNavigateToProfile,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16.0),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: const Color(0xFFE2CBE7), width: 2),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: const BoxDecoration(
                                  color: Color(0xFFFAEEFA),
                                  shape: BoxShape.circle),
                              child: const Icon(Icons.person_outline_rounded,
                                  color: Color(0xFFCD64C5), size: 28),
                            ),
                            const SizedBox(width: 16),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Mi Perfil',
                                      style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFFB52375))),
                                  SizedBox(height: 2),
                                  Text('Configuración y ajustes',
                                      style: TextStyle(
                                          fontSize: 13, color: Colors.black45)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(
    String value,
    String label,
    IconData icon,
    VoidCallback onTap, {
    Color color = const Color(0xFFB52375),
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 150,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFF1EBF9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(value,
                style: TextStyle(
                    fontSize: 24, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                    fontSize: 12, color: color, fontWeight: FontWeight.w400)),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color backgroundColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.25),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: Colors.white, size: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style:
                          const TextStyle(fontSize: 13, color: Colors.white70)),
                ],
              ),
            ),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_forward,
                  color: Colors.white, size: 16),
            ),
          ],
        ),
      ),
    );
  }
}
