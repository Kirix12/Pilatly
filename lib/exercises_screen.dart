import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Importaciones para que el menú lateral navegue correctamente
import 'panel_principal_screen.dart';
import 'appointments_screen.dart';
import 'user_management_screen.dart';
import 'admin_profile_screen.dart';

// ==================== MODELO DE EJERCICIO ====================
class Exercise {
  final String id;
  final String title;
  final String level;
  final int durationMinutes;
  final String videoUrl;
  final String? thumbnailUrl;
  final DateTime createdAt;

  Exercise({
    required this.id,
    required this.title,
    required this.level,
    required this.durationMinutes,
    required this.videoUrl,
    this.thumbnailUrl,
    required this.createdAt,
  });

  factory Exercise.fromJson(Map<String, dynamic> json) {
    return Exercise(
      id: json['id'] ?? '',
      title: json['title'] ?? 'Sin título',
      level: json['level'] ?? 'Intermedio',
      durationMinutes: json['duration_minutes'] ?? 0,
      videoUrl: json['video_url'] ?? '',
      thumbnailUrl: json['thumbnail_url'],
      createdAt: DateTime.parse(
          json['created_at'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'level': level,
      'duration_minutes': durationMinutes,
      'video_url': videoUrl,
      'thumbnail_url': thumbnailUrl,
    };
  }

  Exercise copyWith({
    String? id,
    String? title,
    String? level,
    int? durationMinutes,
    String? videoUrl,
    String? thumbnailUrl,
    DateTime? createdAt,
  }) {
    return Exercise(
      id: id ?? this.id,
      title: title ?? this.title,
      level: level ?? this.level,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      videoUrl: videoUrl ?? this.videoUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

// ==================== PANTALLA DE EJERCICIOS ====================
class ExercisesScreen extends StatefulWidget {
  final Color textDark;
  final Color bgLightMenu;
  final Color itemCardBg;
  final Color btnPurple;

  const ExercisesScreen({
    super.key,
    required this.textDark,
    required this.bgLightMenu,
    required this.itemCardBg,
    required this.btnPurple,
  });

  @override
  State<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends State<ExercisesScreen> {
  late final SupabaseClient supabase;
  List<Exercise> allExercises = [];
  List<Exercise> filteredExercises = [];
  bool isLoading = true;

  // Controllers para búsqueda avanzada
  final TextEditingController searchNameController = TextEditingController();
  final TextEditingController searchDurationController =
      TextEditingController();
  String selectedLevelFilter = 'Todos';
  final List<String> levels = ['Todos', 'Fácil', 'Intermedio', 'Difícil'];

  @override
  void initState() {
    super.initState();
    supabase = Supabase.instance.client;
    _loadExercises();

    // Listeners para búsqueda en tiempo real
    searchNameController.addListener(_filterExercises);
    searchDurationController.addListener(_filterExercises);
  }

  @override
  void dispose() {
    searchNameController.dispose();
    searchDurationController.dispose();
    super.dispose();
  }

  // ==================== CARGAR EJERCICIOS ====================
  Future<void> _loadExercises() async {
    try {
      setState(() => isLoading = true);

      final response = await supabase
          .from('exercises')
          .select()
          .order('created_at', ascending: false);

      setState(() {
        allExercises = List<Exercise>.from(
          response.map((item) => Exercise.fromJson(item)),
        );
        filteredExercises = allExercises;
        isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar ejercicios: $e')),
        );
      }
      setState(() => isLoading = false);
    }
  }

  // ==================== FILTRAR EJERCICIOS AVANZADO ====================
  void _filterExercises() {
    final queryName = searchNameController.text.toLowerCase();
    final queryDuration = searchDurationController.text;

    setState(() {
      filteredExercises = allExercises.where((exercise) {
        // Filtro por nombre
        final matchesName = queryName.isEmpty ||
            exercise.title.toLowerCase().contains(queryName);

        // Filtro por nivel
        final matchesLevel = selectedLevelFilter == 'Todos' ||
            exercise.level == selectedLevelFilter;

        // Filtro por duración
        bool matchesDuration = true;
        if (queryDuration.isNotEmpty) {
          try {
            final duration = int.parse(queryDuration);
            matchesDuration = exercise.durationMinutes == duration;
          } catch (e) {
            matchesDuration = false;
          }
        }

        return matchesName && matchesLevel && matchesDuration;
      }).toList();
    });
  }

  // ==================== LIMPIAR FILTROS ====================
  void _clearFilters() {
    setState(() {
      searchNameController.clear();
      searchDurationController.clear();
      selectedLevelFilter = 'Todos';
      filteredExercises = allExercises;
    });
  }

  // ==================== CREAR EJERCICIO ====================
  Future<void> _createExercise(Exercise exercise) async {
    try {
      await supabase.from('exercises').insert(exercise.toJson());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✓ Ejercicio creado exitosamente')),
        );
      }
      _loadExercises();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al crear: $e')),
        );
      }
    }
  }

  // ==================== ACTUALIZAR EJERCICIO ====================
  Future<void> _updateExercise(Exercise exercise) async {
    try {
      await supabase
          .from('exercises')
          .update(exercise.toJson())
          .eq('id', exercise.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✓ Ejercicio actualizado')),
        );
      }
      _loadExercises();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al actualizar: $e')),
        );
      }
    }
  }

  // ==================== ELIMINAR EJERCICIO ====================
  Future<void> _deleteExercise(String id) async {
    try {
      await supabase.from('exercises').delete().eq('id', id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✓ Ejercicio eliminado')),
        );
      }
      _loadExercises();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al eliminar: $e')),
        );
      }
    }
  }

  // ==================== MOSTRAR MODAL DE FORMULARIO ====================
  void _showExerciseForm({Exercise? exercise}) {
    final titleController = TextEditingController(text: exercise?.title ?? '');
    final durationController = TextEditingController(
      text: exercise?.durationMinutes.toString() ?? '',
    );
    final videoUrlController =
        TextEditingController(text: exercise?.videoUrl ?? '');
    final thumbnailUrlController =
        TextEditingController(text: exercise?.thumbnailUrl ?? '');
    String selectedLevel = exercise?.level ?? 'Intermedio';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          exercise == null ? 'Nuevo Ejercicio' : 'Editar Ejercicio',
          style: TextStyle(color: widget.textDark, fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Título
              TextField(
                controller: titleController,
                decoration: InputDecoration(
                  labelText: 'Título del ejercicio',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  prefixIcon: const Icon(Icons.fitness_center),
                ),
              ),
              const SizedBox(height: 12),

              // Nivel (Dropdown)
              DropdownButtonFormField<String>(
                value: selectedLevel,
                decoration: InputDecoration(
                  labelText: 'Nivel de dificultad',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  prefixIcon: const Icon(Icons.trending_up),
                ),
                items: ['Fácil', 'Intermedio', 'Difícil']
                    .map((level) => DropdownMenuItem(
                          value: level,
                          child: Text(level),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) selectedLevel = value;
                },
              ),
              const SizedBox(height: 12),

              // Duración en minutos
              TextField(
                controller: durationController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Duración (minutos)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  prefixIcon: const Icon(Icons.schedule),
                ),
              ),
              const SizedBox(height: 12),

              // URL del video
              TextField(
                controller: videoUrlController,
                decoration: InputDecoration(
                  labelText: 'URL del video',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  prefixIcon: const Icon(Icons.videocam),
                ),
              ),
              const SizedBox(height: 12),

              // URL de la miniatura
              TextField(
                controller: thumbnailUrlController,
                decoration: InputDecoration(
                  labelText: 'URL de la miniatura (opcional)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  prefixIcon: const Icon(Icons.image),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.btnPurple,
            ),
            onPressed: () {
              final duration = int.tryParse(durationController.text) ?? 0;

              if (titleController.text.isEmpty ||
                  videoUrlController.text.isEmpty ||
                  duration == 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Por favor completa todos los campos'),
                  ),
                );
                return;
              }

              final newExercise = Exercise(
                id: exercise?.id ?? '',
                title: titleController.text,
                level: selectedLevel,
                durationMinutes: duration,
                videoUrl: videoUrlController.text,
                thumbnailUrl: thumbnailUrlController.text.isEmpty
                    ? null
                    : thumbnailUrlController.text,
                createdAt: exercise?.createdAt ?? DateTime.now(),
              );

              Navigator.pop(context);

              if (exercise == null) {
                _createExercise(newExercise);
              } else {
                _updateExercise(newExercise);
              }
            },
            child: Text(exercise == null ? 'Crear' : 'Actualizar'),
          ),
        ],
      ),
    );
  }

  // ==================== MOSTRAR MENÚ DE OPCIONES ====================
  void _showExerciseMenu(Exercise exercise) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit, color: Colors.blue),
              title: const Text('Editar'),
              onTap: () {
                Navigator.pop(context);
                _showExerciseForm(exercise: exercise);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Eliminar'),
              onTap: () {
                Navigator.pop(context);
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('¿Eliminar ejercicio?'),
                    content: Text(
                        '¿Estás seguro de que quieres eliminar "${exercise.title}"?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancelar'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          _deleteExercise(exercise.id);
                        },
                        child: const Text('Eliminar'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ==================== OBTENER COLOR POR NIVEL ====================
  Color _getColorByLevel(String level) {
    switch (level.toLowerCase()) {
      case 'fácil':
        return const Color(0xFFD4EDDA);
      case 'intermedio':
        return const Color(0xFFFFF3CD);
      case 'difícil':
        return const Color(0xFFF8D7DA);
      default:
        return widget.itemCardBg;
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color bgWhite = Color(0xFFFFFFFF);

    return Scaffold(
      backgroundColor: bgWhite,
      body: SafeArea(
        child: Row(
          children: [
            // ================= MENU LATERAL FIJO =================
            Container(
              width: 80,
              color: widget.textDark,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 20.0, bottom: 20.0),
                    child: Text('Pilatly',
                        style: TextStyle(
                            color: widget.bgLightMenu,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                  ),
                  Container(
                    width: 55,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                        color: widget.itemCardBg.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(30)),
                    child: Column(
                      children: [
                        IconButton(
                            icon: const Icon(Icons.circle_outlined,
                                color: Colors.black, size: 28),
                            onPressed: () {
                              Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) =>
                                          const PanelPrincipalScreen()),
                                  (route) => false);
                            }),
                        const SizedBox(height: 20),
                        IconButton(
                            icon: const Icon(Icons.accessibility_new,
                                color: Colors.black, size: 28),
                            onPressed: () {
                              Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) =>
                                          UserManagementScreen(
                                              textDark: widget.textDark,
                                              bgLightMenu: widget.bgLightMenu,
                                              itemCardBg: widget.itemCardBg,
                                              btnPurple: widget.btnPurple)));
                            }),
                        const SizedBox(height: 20),
                        IconButton(
                            icon: const Icon(Icons.calendar_month,
                                color: Colors.black, size: 28),
                            onPressed: () {
                              Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) => AppointmentsScreen(
                                          textDark: widget.textDark,
                                          bgLightMenu: widget.bgLightMenu,
                                          itemCardBg: widget.itemCardBg,
                                          btnPurple: widget.btnPurple,
                                          bgSidebar: widget.textDark)));
                            }),
                        const SizedBox(height: 20),
                        const Icon(Icons.directions_walk,
                            color: Colors.black, size: 28),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Container(
                    decoration: BoxDecoration(
                        color: bgWhite, borderRadius: BorderRadius.circular(8)),
                    child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.black),
                        onPressed: () => Navigator.pop(context)),
                  ),
                  const SizedBox(height: 15),
                  IconButton(
                      icon: Icon(Icons.account_circle,
                          color: widget.bgLightMenu, size: 45),
                      onPressed: () {
                        Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                                builder: (context) => AdminProfileScreen(
                                    textDark: widget.textDark,
                                    btnPurple: widget.btnPurple)));
                      }),
                  const SizedBox(height: 15),
                ],
              ),
            ),

            // ================= CONTENIDO PRINCIPAL =================
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ejercicios',
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: widget.textDark)),
                    const SizedBox(height: 20),

                    // ==================== SECCIÓN DE BÚSQUEDA AVANZADA ====================
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: widget.itemCardBg.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: widget.itemCardBg.withValues(alpha: 0.5),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Búsqueda Avanzada',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: widget.textDark,
                                ),
                              ),
                              if (searchNameController.text.isNotEmpty ||
                                  searchDurationController.text.isNotEmpty ||
                                  selectedLevelFilter != 'Todos')
                                GestureDetector(
                                  onTap: _clearFilters,
                                  child: Text(
                                    'Limpiar filtros',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: widget.btnPurple,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Búsqueda por nombre
                          TextField(
                            controller: searchNameController,
                            decoration: InputDecoration(
                              hintText: 'Buscar por nombre...',
                              prefixIcon: const Icon(Icons.search, size: 18),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    const BorderSide(color: Colors.grey),
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              hintStyle: const TextStyle(
                                color: Colors.grey,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Filtro por nivel
                          DropdownButtonFormField<String>(
                            value: selectedLevelFilter,
                            decoration: InputDecoration(
                              labelText: 'Filtrar por nivel',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              prefixIcon:
                                  const Icon(Icons.trending_up, size: 18),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                            ),
                            items: levels
                                .map((level) => DropdownMenuItem(
                                      value: level,
                                      child: Text(level),
                                    ))
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                selectedLevelFilter = value ?? 'Todos';
                                _filterExercises();
                              });
                            },
                          ),
                          const SizedBox(height: 10),

                          // Búsqueda por duración
                          TextField(
                            controller: searchDurationController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              hintText: 'Buscar por duración (ej: 5)...',
                              prefixIcon: const Icon(Icons.schedule, size: 18),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    const BorderSide(color: Colors.grey),
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              hintStyle: const TextStyle(
                                color: Colors.grey,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Botón para agregar nuevo ejercicio
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: widget.btnPurple,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15))),
                        onPressed: () => _showExerciseForm(),
                        child: const Text('+ Nuevo ejercicio',
                            style:
                                TextStyle(color: Colors.white, fontSize: 11)),
                      ),
                    ),
                    const SizedBox(height: 15),

                    // ==================== TABLA DE EJERCICIOS ====================
                    if (isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20.0),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (filteredExercises.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Text(
                            searchNameController.text.isEmpty &&
                                    searchDurationController.text.isEmpty &&
                                    selectedLevelFilter == 'Todos'
                                ? 'No hay ejercicios disponibles'
                                : 'No se encontraron ejercicios con los filtros seleccionados',
                            style: const TextStyle(
                                fontSize: 14, color: Colors.grey),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    else ...[
                      _buildTableHeader(widget.itemCardBg),
                      const SizedBox(height: 5),
                      ...List.generate(
                        filteredExercises.length,
                        (index) {
                          final exercise = filteredExercises[index];
                          return _buildVideoItem(
                            exercise,
                            index.isEven
                                ? widget.bgLightMenu
                                : widget.itemCardBg,
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTableHeader(Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: const Row(
        children: [
          Expanded(
              flex: 25,
              child: Text('Video',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
          Expanded(
              flex: 25,
              child: Text('Nivel',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
          Expanded(
              flex: 25,
              child: Text('Duración',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
          Expanded(
              flex: 25,
              child: Text('Editar',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Widget _buildVideoItem(Exercise exercise, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
            color: _getColorByLevel(exercise.level),
            borderRadius: BorderRadius.circular(25)),
        child: Row(
          children: [
            Expanded(
              flex: 25,
              child: Text(
                exercise.title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              flex: 25,
              child: Text(
                exercise.level,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              flex: 25,
              child: Text(
                '${exercise.durationMinutes} min',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11),
              ),
            ),
            Expanded(
              flex: 25,
              child: GestureDetector(
                onTap: () => _showExerciseMenu(exercise),
                child: const Icon(Icons.more_vert, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
