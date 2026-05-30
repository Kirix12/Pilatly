import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart'; // 👈 Agregar al pubspec.yaml

class VideosScreen extends StatefulWidget {
  const VideosScreen({super.key});

  @override
  State<VideosScreen> createState() => _VideosScreenState();
}

class _VideosScreenState extends State<VideosScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  int _selectedCategoryIndex = 0;
  List<Map<String, dynamic>> _allVideos = [];
  Set<String> _favoriteIds = {};
  bool _isLoading = true;

  final List<String> _categories = [
    'Todos',
    'Fundamentos',
    'Core',
    'Flexibilidad',
    'Desafío',
    'Terapéutico',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // ==================== EXTRAER ID DE YOUTUBE ====================
  String? _extractYoutubeId(String? url) {
    if (url == null || url.isEmpty) return null;

    // Soporta: youtu.be/ID, youtube.com/watch?v=ID, youtube.com/shorts/ID, youtube.com/embed/ID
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

  // Retorna la mejor miniatura disponible de YouTube
  String? _getYoutubeThumbnail(String? url) {
    final id = _extractYoutubeId(url);
    if (id == null) return null;
    // maxresdefault es la mayor calidad; hqdefault como fallback
    return 'https://img.youtube.com/vi/$id/hqdefault.jpg';
  }

  // ==================== CARGAR DATOS ====================
  Future<void> _loadData() async {
    try {
      setState(() => _isLoading = true);

      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      final exercisesResponse = await _supabase
          .from('exercises')
          .select()
          .order('created_at', ascending: false);

      final favoritesResponse = await _supabase
          .from('exercise_favorites')
          .select('exercise_id')
          .eq('user_id', userId);

      setState(() {
        _allVideos = (exercisesResponse as List).cast<Map<String, dynamic>>();
        _favoriteIds = (favoritesResponse as List)
            .map((f) => f['exercise_id'].toString())
            .toSet();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnack('Error al cargar videos: $e', isError: true);
    }
  }

  // ==================== TOGGLE FAVORITO ====================
  Future<void> _toggleFavorite(String exerciseId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    final isFav = _favoriteIds.contains(exerciseId);

    setState(() {
      if (isFav) {
        _favoriteIds.remove(exerciseId);
      } else {
        _favoriteIds.add(exerciseId);
      }
    });

    try {
      if (isFav) {
        await _supabase
            .from('exercise_favorites')
            .delete()
            .eq('user_id', userId)
            .eq('exercise_id', exerciseId);
      } else {
        await _supabase.from('exercise_favorites').insert({
          'user_id': userId,
          'exercise_id': exerciseId,
        });
      }
    } catch (e) {
      setState(() {
        if (isFav) {
          _favoriteIds.add(exerciseId);
        } else {
          _favoriteIds.remove(exerciseId);
        }
      });
      _showSnack('Error al actualizar favorito', isError: true);
    }
  }

  // ==================== ABRIR VIDEO ====================
  Future<void> _openVideo(Map<String, dynamic> video) async {
    final videoUrl = video['video_url']?.toString();

    if (videoUrl == null || videoUrl.isEmpty) {
      _showSnack('Este video no está disponible aún', isError: true);
      return;
    }

    final uri = Uri.tryParse(videoUrl);
    if (uri == null) {
      _showSnack('URL inválida', isError: true);
      return;
    }

    // Intenta abrir en la app de YouTube; si no, en el navegador
    final youtubeId = _extractYoutubeId(videoUrl);
    Uri? launchUri;

    if (youtubeId != null) {
      // Abre directo en la app de YouTube si está instalada
      final appUri = Uri.parse('youtube://www.youtube.com/watch?v=$youtubeId');
      if (await canLaunchUrl(appUri)) {
        launchUri = appUri;
      } else {
        launchUri = Uri.parse('https://www.youtube.com/watch?v=$youtubeId');
      }
    } else {
      launchUri = uri;
    }

    try {
      await launchUrl(launchUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      _showSnack('No se pudo abrir el video', isError: true);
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
    final selectedCategory = _categories[_selectedCategoryIndex];

    final filteredVideos = _allVideos.where((video) {
      if (selectedCategory == 'Todos') return true;
      return video['category'] == selectedCategory;
    }).toList();

    final totalFavorites = _favoriteIds.length;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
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
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.25),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.videocam_rounded,
                            color: Colors.white, size: 26),
                      ),
                      const SizedBox(width: 14),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Clases en Casa',
                              style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white)),
                          SizedBox(height: 2),
                          Text('Practica cuando quieras',
                              style: TextStyle(
                                  fontSize: 13, color: Colors.white70)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildHeaderStat(_allVideos.length.toString(), 'Videos',
                          Icons.video_library_rounded),
                      _buildHeaderStat(filteredVideos.length.toString(),
                          'Categoría', Icons.trending_up_rounded),
                      _buildHeaderStat(totalFavorites.toString(), 'Favoritos',
                          Icons.favorite_rounded),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // ==================== CATEGORÍAS ====================
            SizedBox(
              height: 38,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  final isSelected = _selectedCategoryIndex == index;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () =>
                          setState(() => _selectedCategoryIndex = index),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 22, vertical: 6),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFFB6F92)
                              : const Color(0xFFFFF0F3),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Center(
                          child: Text(
                            _categories[index],
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFFFB6F92),
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Divider(color: Color(0xFFF0F0F0), thickness: 1),
            ),

            // ==================== TÍTULO SECCIÓN ====================
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    selectedCategory == 'Todos'
                        ? 'Todas las Clases'
                        : selectedCategory,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF800F2F)),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFB6F92),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${filteredVideos.length} videos',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),

            // ==================== LISTA ====================
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filteredVideos.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.video_library_outlined,
                                  size: 60, color: Colors.black12),
                              const SizedBox(height: 12),
                              Text(
                                selectedCategory == 'Todos'
                                    ? 'No hay videos disponibles'
                                    : 'No hay videos en "$selectedCategory"',
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 14),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadData,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: filteredVideos.length + 1,
                            itemBuilder: (context, index) {
                              if (index == filteredVideos.length)
                                return _buildWeeklyBanner();
                              return _buildVideoItem(filteredVideos[index]);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== CARD DE VIDEO ====================
  Widget _buildVideoItem(Map<String, dynamic> video) {
    final exerciseId = video['id'].toString();
    final isFav = _favoriteIds.contains(exerciseId);
    final durationMinutes = video['duration_minutes'] ?? 0;
    final rating = video['rating'] ?? 5.0;

    // 👇 Prioridad: thumbnail_url del DB → miniatura de YouTube → null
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
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ===== THUMBNAIL =====
          GestureDetector(
            onTap: () => _openVideo(video), // 👈 tap en toda la imagen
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
                  // 👇 Imagen con ClipRRect para respetar el borderRadius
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
                        // Mientras carga
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            color: const Color(0xFFD6476C),
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white54,
                                strokeWidth: 2,
                              ),
                            ),
                          );
                        },
                        // Si falla la carga muestra el fondo rosa
                        errorBuilder: (context, error, stackTrace) {
                          return Container(color: const Color(0xFFD6476C));
                        },
                      ),
                    ),

                  // Overlay oscuro sobre la imagen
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

                  // Botón favorito
                  Positioned(
                    top: 12,
                    right: 12,
                    child: GestureDetector(
                      onTap: () => _toggleFavorite(exerciseId),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.25),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isFav
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: isFav ? const Color(0xFFFB6F92) : Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),

                  // Botón play centrado
                  Center(
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.play_arrow_rounded,
                          color: Color(0xFFD6476C), size: 32),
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
                        borderRadius: BorderRadius.circular(8),
                      ),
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

          // ===== INFO =====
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
                      child: Text(
                        video['level'] ?? 'Todos',
                        style: TextStyle(
                            color: levelColor,
                            fontSize: 11,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(video['instructor'] ?? 'Instructor',
                    style:
                        const TextStyle(fontSize: 13, color: Colors.black38)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        color: Colors.amber, size: 18),
                    const SizedBox(width: 2),
                    Text(rating.toString(),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Colors.black87)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _toggleFavorite(exerciseId),
                      child: Icon(
                        isFav
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_add_outlined,
                        color: const Color(0xFFFB6F92),
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderStat(String value, String label, IconData icon) {
    return Container(
      width: 95,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
          Text(label,
              style: const TextStyle(fontSize: 11, color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _buildWeeklyBanner() {
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F3),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFC2D1), width: 1.5),
      ),
      child: const Row(
        children: [
          Icon(Icons.video_collection_rounded,
              color: Color(0xFFFB6F92), size: 28),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nuevos videos cada semana',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF800F2F))),
                SizedBox(height: 2),
                Text(
                  'Accede a nuestra biblioteca completa de clases y practica a tu propio ritmo desde casa.',
                  style: TextStyle(
                      fontSize: 12, color: Color(0xFFFB6F92), height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
