import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _favorites = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    try {
      setState(() => _isLoading = true);

      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      // Trae favoritos junto con los datos del ejercicio
      final response = await _supabase
          .from('exercise_favorites')
          .select('exercise_id, exercises(*)')
          .eq('user_id', userId);

      setState(() {
        _favorites = (response as List)
            .map((f) => f['exercises'] as Map<String, dynamic>)
            .where((e) => e.isNotEmpty)
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnack('Error al cargar favoritos: $e', isError: true);
    }
  }

  Future<void> _removeFavorite(String exerciseId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    // Optimistic: quitar de la lista inmediatamente
    setState(() {
      _favorites.removeWhere((e) => e['id'].toString() == exerciseId);
    });

    try {
      await _supabase
          .from('exercise_favorites')
          .delete()
          .eq('user_id', userId)
          .eq('exercise_id', exerciseId);
    } catch (e) {
      _showSnack('Error al quitar favorito', isError: true);
      _loadFavorites(); // Recargar si falla
    }
  }

  Future<void> _openVideo(Map<String, dynamic> video) async {
    final videoUrl = video['video_url']?.toString();
    if (videoUrl == null || videoUrl.isEmpty) {
      _showSnack('Video no disponible aún', isError: true);
      return;
    }

    final youtubeId = _extractYoutubeId(videoUrl);
    Uri launchUri;

    if (youtubeId != null) {
      final appUri = Uri.parse('youtube://www.youtube.com/watch?v=$youtubeId');
      if (await canLaunchUrl(appUri)) {
        launchUri = appUri;
      } else {
        launchUri = Uri.parse('https://www.youtube.com/watch?v=$youtubeId');
      }
    } else {
      launchUri = Uri.parse(videoUrl);
    }

    try {
      await launchUrl(launchUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      _showSnack('No se pudo abrir el video', isError: true);
    }
  }

  String? _extractYoutubeId(String? url) {
    if (url == null || url.isEmpty) return null;
    final patterns = [
      RegExp(r'youtu\.be\/([a-zA-Z0-9_-]{11})'),
      RegExp(r'youtube\.com\/watch\?v=([a-zA-Z0-9_-]{11})'),
      RegExp(r'youtube\.com\/shorts\/([a-zA-Z0-9_-]{11})'),
      RegExp(r'youtube\.com\/embed\/([a-zA-Z0-9_-]{11})'),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(url);
      if (match != null) return match.group(1);
    }
    return null;
  }

  String? _getYoutubeThumbnail(String? url) {
    final id = _extractYoutubeId(url);
    if (id == null) return null;
    return 'https://img.youtube.com/vi/$id/hqdefault.jpg';
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.redAccent : Colors.green,
    ));
  }

  void _showRemoveDialog(String exerciseId, String title) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Quitar favorito',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('¿Quieres quitar "$title" de tus favoritos?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFA6B8E),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            onPressed: () {
              Navigator.pop(ctx);
              _removeFavorite(exerciseId);
            },
            child: const Text('Quitar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // ==================== CABECERA ====================
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFF7597), Color(0xFFFB6F92)],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Botón atrás
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.25),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white, size: 18),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.25),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.favorite_rounded,
                            color: Colors.white, size: 26),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Mis Favoritos',
                              style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white)),
                          const SizedBox(height: 2),
                          Text(
                            _isLoading
                                ? 'Cargando...'
                                : '${_favorites.length} ejercicio${_favorites.length == 1 ? '' : 's'} guardado${_favorites.length == 1 ? '' : 's'}',
                            style: const TextStyle(
                                fontSize: 13, color: Colors.white70),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ==================== LISTA ====================
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _favorites.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.favorite_border_rounded,
                                  size: 64, color: Colors.black12),
                              const SizedBox(height: 16),
                              const Text('No tienes favoritos aún',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black38)),
                              const SizedBox(height: 8),
                              const Text(
                                'Ve a Clases en Casa y guarda\nlos ejercicios que más te gusten',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 13, color: Colors.black26),
                              ),
                              const SizedBox(height: 24),
                              ElevatedButton.icon(
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(Icons.arrow_back_rounded,
                                    size: 18),
                                label: const Text('Volver al inicio'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFB6F92),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14)),
                                  elevation: 0,
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadFavorites,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 18),
                            itemCount: _favorites.length,
                            itemBuilder: (context, index) =>
                                _buildFavoriteCard(_favorites[index]),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== CARD FAVORITO ====================
  Widget _buildFavoriteCard(Map<String, dynamic> video) {
    final exerciseId = video['id'].toString();
    final durationMinutes = video['duration_minutes'] ?? 0;
    final dbThumbnail = video['thumbnail_url']?.toString() ?? '';
    final youtubeThumbnail =
        _getYoutubeThumbnail(video['video_url']?.toString());
    final thumbnailUrl =
        dbThumbnail.isNotEmpty ? dbThumbnail : youtubeThumbnail;
    final hasThumbnail = thumbnailUrl != null;

    Color levelColor;
    Color levelBg;
    if (video['level'] == 'Avanzado') {
      levelColor = Colors.white;
      levelBg = const Color(0xFFC9184A);
    } else if (video['level'] == 'Intermedio') {
      levelColor = Colors.white;
      levelBg = const Color(0xFFFF5D8F);
    } else {
      levelColor = const Color(0xFFFB6F92);
      levelBg = const Color(0xFFFFF0F3);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 12,
              offset: const Offset(0, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thumbnail
          GestureDetector(
            onTap: () => _openVideo(video),
            child: Container(
              height: 145,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFD6476C),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Stack(
                children: [
                  if (hasThumbnail)
                    ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                      child: Image.network(
                        thumbnailUrl!,
                        width: double.infinity,
                        height: 145,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            color: const Color(0xFFD6476C),
                            child: const Center(
                              child: CircularProgressIndicator(
                                  color: Colors.white54, strokeWidth: 2),
                            ),
                          );
                        },
                        errorBuilder: (_, __, ___) =>
                            Container(color: const Color(0xFFD6476C)),
                      ),
                    ),
                  if (hasThumbnail)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.25),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(24),
                          topRight: Radius.circular(24),
                        ),
                      ),
                    ),

                  // Botón quitar favorito
                  Positioned(
                    top: 12,
                    right: 12,
                    child: GestureDetector(
                      onTap: () =>
                          _showRemoveDialog(exerciseId, video['title'] ?? ''),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.25),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.favorite_rounded,
                            color: Color(0xFFFB6F92), size: 20),
                      ),
                    ),
                  ),

                  // Play
                  const Center(
                    child: SizedBox(
                      width: 50,
                      height: 50,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                            color: Colors.white, shape: BoxShape.circle),
                        child: Icon(Icons.play_arrow_rounded,
                            color: Color(0xFFD6476C), size: 32),
                      ),
                    ),
                  ),

                  // Duración
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time_rounded,
                              color: Colors.white, size: 12),
                          const SizedBox(width: 4),
                          Text('$durationMinutes min',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Info
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        video['title'] ?? 'Sin título',
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF7A1B38)),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: levelBg,
                          borderRadius: BorderRadius.circular(10)),
                      child: Text(video['level'] ?? 'Todos',
                          style: TextStyle(
                              color: levelColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(video['instructor'] ?? 'Instructor',
                    style:
                        const TextStyle(fontSize: 13, color: Colors.black38)),
                const SizedBox(height: 10),
                // Categoría
                if (video['category'] != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0F3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(video['category'],
                        style: const TextStyle(
                            color: Color(0xFFFB6F92),
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
