import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:table_calendar/table_calendar.dart';

// Importaciones de las pantallas de administración para mantener el menú funcional
import 'panel_principal_screen.dart';
import 'admin_profile_screen.dart';
import 'user_management_screen.dart';
import 'exercises_screen.dart';

// ==================== MODELO DE CITA ====================
class Appointment {
  final String id;
  final String userId;
  final String title;
  final DateTime dateTime;
  final String status;
  final DateTime createdAt;

  Appointment({
    required this.id,
    required this.userId,
    required this.title,
    required this.dateTime,
    required this.status,
    required this.createdAt,
  });

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      title: json['title'] ?? '',
      dateTime: DateTime.parse(json['date_time'] ?? DateTime.now().toString()),
      status: json['status'] ?? 'pendiente',
      createdAt:
          DateTime.parse(json['created_at'] ?? DateTime.now().toString()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'title': title,
      'date_time': dateTime.toIso8601String(),
      'status': status,
    };
  }

  Appointment copyWith({
    String? id,
    String? userId,
    String? title,
    DateTime? dateTime,
    String? status,
    DateTime? createdAt,
  }) {
    return Appointment(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      dateTime: dateTime ?? this.dateTime,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

// ==================== PANTALLA PRINCIPAL ====================
class AppointmentsScreen extends StatefulWidget {
  final Color textDark;
  final Color bgLightMenu;
  final Color itemCardBg;
  final Color btnPurple;
  final Color bgSidebar;

  const AppointmentsScreen({
    super.key,
    required this.textDark,
    required this.bgLightMenu,
    required this.itemCardBg,
    required this.btnPurple,
    required this.bgSidebar,
  });

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  late SupabaseClient _supabase;
  List<Appointment> allAppointments = [];
  List<Appointment> filteredAppointments = [];
  List<Appointment> selectedDateAppointments = [];
  bool isLoading = true;

  // Búsqueda avanzada
  final TextEditingController searchTitleController = TextEditingController();
  final TextEditingController searchUserIdController = TextEditingController();
  String selectedStatusFilter = 'Todos';
  final List<String> statusOptions = [
    'Todos',
    'pendiente',
    'confirmada',
    'completada',
    'cancelada'
  ];

  // Calendario
  late DateTime _focusedDay;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    _supabase = Supabase.instance.client;
    _focusedDay = DateTime.now();
    _selectedDay = DateTime.now();
    _loadAppointments();

    searchTitleController.addListener(_filterAppointments);
    searchUserIdController.addListener(_filterAppointments);
  }

  @override
  void dispose() {
    searchTitleController.dispose();
    searchUserIdController.dispose();
    super.dispose();
  }

  // ==================== CARGAR CITAS ====================
  Future<void> _loadAppointments() async {
    try {
      setState(() => isLoading = true);

      final response = await _supabase
          .from('appointments')
          .select()
          .order('date_time', ascending: false);

      final appointments =
          (response as List).map((e) => Appointment.fromJson(e)).toList();

      setState(() {
        allAppointments = appointments;
        filteredAppointments = appointments;
        _updateSelectedDateAppointments();
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      _showSnackBar('Error al cargar citas: $e', isError: true);
    }
  }

  // ==================== ACTUALIZAR CITAS DEL DÍA SELECCIONADO ====================
  void _updateSelectedDateAppointments() {
    selectedDateAppointments = filteredAppointments.where((apt) {
      return apt.dateTime.year == _selectedDay.year &&
          apt.dateTime.month == _selectedDay.month &&
          apt.dateTime.day == _selectedDay.day;
    }).toList();
  }

  // ==================== BÚSQUEDA AVANZADA ====================
  void _filterAppointments() {
    final queryTitle = searchTitleController.text.toLowerCase();
    final queryUserId = searchUserIdController.text.toLowerCase();

    setState(() {
      filteredAppointments = allAppointments.where((appointment) {
        final matchesTitle = queryTitle.isEmpty ||
            appointment.title.toLowerCase().contains(queryTitle);

        final matchesUserId = queryUserId.isEmpty ||
            appointment.userId.toLowerCase().contains(queryUserId);

        final matchesStatus = selectedStatusFilter == 'Todos' ||
            appointment.status == selectedStatusFilter;

        return matchesTitle && matchesUserId && matchesStatus;
      }).toList();

      _updateSelectedDateAppointments();
    });
  }

  // ==================== LIMPIAR FILTROS ====================
  void _clearFilters() {
    setState(() {
      searchTitleController.clear();
      searchUserIdController.clear();
      selectedStatusFilter = 'Todos';
      filteredAppointments = allAppointments;
      _updateSelectedDateAppointments();
    });
  }

  // ==================== CREAR CITA ====================
  Future<void> _createAppointment(
      String title, DateTime dateTime, String status) async {
    try {
      final userId = _supabase.auth.currentUser?.id ?? 'current_user_id';

      await _supabase.from('appointments').insert({
        'user_id': userId,
        'title': title,
        'date_time': dateTime.toIso8601String(),
        'status': status,
      });

      _loadAppointments();
      _showSnackBar('✓ Cita creada exitosamente');
    } catch (e) {
      _showSnackBar('Error al crear cita: $e', isError: true);
    }
  }

  // ==================== ACTUALIZAR CITA ====================
  Future<void> _updateAppointment(
      String id, String title, DateTime dateTime, String status) async {
    try {
      await _supabase.from('appointments').update({
        'title': title,
        'date_time': dateTime.toIso8601String(),
        'status': status,
      }).eq('id', id);

      _loadAppointments();
      _showSnackBar('✓ Cita actualizada exitosamente');
    } catch (e) {
      _showSnackBar('Error al actualizar cita: $e', isError: true);
    }
  }

  // ==================== ELIMINAR CITA ====================
  Future<void> _deleteAppointment(String id) async {
    try {
      await _supabase.from('appointments').delete().eq('id', id);

      _loadAppointments();
      _showSnackBar('✓ Cita eliminada exitosamente');
    } catch (e) {
      _showSnackBar('Error al eliminar cita: $e', isError: true);
    }
  }

  // ==================== FORMULARIO MODAL ====================
  void _showAppointmentForm({Appointment? appointment}) {
    final titleController =
        TextEditingController(text: appointment?.title ?? '');
    DateTime selectedDateTime = appointment?.dateTime ?? DateTime.now();
    String selectedStatus = appointment?.status ?? 'pendiente';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(
            appointment == null ? 'Nueva cita' : 'Editar cita',
            style:
                TextStyle(color: widget.textDark, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Campo de título
                TextField(
                  controller: titleController,
                  decoration: InputDecoration(
                    labelText: 'Título de la cita',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    prefixIcon: const Icon(Icons.event),
                  ),
                ),
                const SizedBox(height: 15),

                // Selector de fecha y hora
                ListTile(
                  title: const Text('Fecha y Hora'),
                  subtitle: Text(
                    DateFormat('dd/MM/yyyy HH:mm').format(selectedDateTime),
                  ),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDateTime,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(selectedDateTime),
                      );
                      if (time != null) {
                        setState(() {
                          selectedDateTime = DateTime(
                            date.year,
                            date.month,
                            date.day,
                            time.hour,
                            time.minute,
                          );
                        });
                      }
                    }
                  },
                ),
                const SizedBox(height: 15),

                // Selector de estado
                DropdownButtonFormField<String>(
                  value: selectedStatus,
                  decoration: InputDecoration(
                    labelText: 'Estado',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    prefixIcon: const Icon(Icons.check_circle_outline),
                  ),
                  items: statusOptions
                      .where((s) => s != 'Todos')
                      .map((status) => DropdownMenuItem(
                            value: status,
                            child: Text(_capitalizeName(status)),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedStatus = value);
                    }
                  },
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
                if (titleController.text.isNotEmpty) {
                  if (appointment == null) {
                    _createAppointment(
                        titleController.text, selectedDateTime, selectedStatus);
                  } else {
                    _updateAppointment(appointment.id, titleController.text,
                        selectedDateTime, selectedStatus);
                  }
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Por favor completa todos los campos')),
                  );
                }
              },
              child: Text(appointment == null ? 'Crear' : 'Actualizar',
                  style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== MENÚ DE OPCIONES ====================
  void _showAppointmentMenu(Appointment appointment) {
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
                _showAppointmentForm(appointment: appointment);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.check_circle_outline, color: Colors.green),
              title: const Text('Marcar como completada'),
              onTap: () {
                Navigator.pop(context);
                _updateAppointment(
                  appointment.id,
                  appointment.title,
                  appointment.dateTime,
                  'completada',
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title:
                  const Text('Eliminar', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _showDeleteConfirmation(appointment.id, appointment.title);
              },
            ),
          ],
        ),
      ),
    );
  }

  // ==================== DIÁLOGO DE CONFIRMACIÓN ====================
  void _showDeleteConfirmation(String id, String title) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar cita?'),
        content: Text('¿Estás seguro de que quieres eliminar "$title"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              _deleteAppointment(id);
            },
            child:
                const Text('Eliminar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ==================== SNACKBAR ====================
  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ==================== COLOR POR ESTADO ====================
  Color _getStatusColor(String status) {
    switch (status) {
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

  // ==================== OBTENER CITAS POR DÍA ====================
  List<Appointment> _getAppointmentsForDay(DateTime day) {
    return filteredAppointments.where((apt) {
      return apt.dateTime.year == day.year &&
          apt.dateTime.month == day.month &&
          apt.dateTime.day == day.day;
    }).toList();
  }

  // ==================== CAPITALIZAR NOMBRES ====================
  String _capitalizeName(String name) {
    return name.substring(0, 1).toUpperCase() + name.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    const Color bgWhite = Color(0xFFFFFFFF);

    return Scaffold(
      backgroundColor: bgWhite,
      body: SafeArea(
        child: Row(
          children: [
            // ================= MENU LATERAL =================
            Container(
              width: 80,
              color: widget.bgSidebar,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 20.0, bottom: 20.0),
                    child: Text(
                      'Pilatly',
                      style: TextStyle(
                        color: widget.bgLightMenu,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    width: 55,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      color: widget.itemCardBg.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(30),
                    ),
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
                              (route) => false,
                            );
                          },
                        ),
                        const SizedBox(height: 20),
                        IconButton(
                          icon: const Icon(Icons.accessibility_new,
                              color: Colors.black, size: 28),
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => UserManagementScreen(
                                  textDark: widget.textDark,
                                  bgLightMenu: widget.bgLightMenu,
                                  itemCardBg: widget.itemCardBg,
                                  btnPurple: widget.btnPurple,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 20),
                        IconButton(
                          icon: const Icon(Icons.calendar_month,
                              color: Colors.black, size: 28),
                          onPressed: () {},
                        ),
                        const SizedBox(height: 20),
                        IconButton(
                          icon: const Icon(Icons.directions_walk,
                              color: Colors.black, size: 28),
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ExercisesScreen(
                                  textDark: widget.textDark,
                                  bgLightMenu: widget.bgLightMenu,
                                  itemCardBg: widget.itemCardBg,
                                  btnPurple: widget.btnPurple,
                                ),
                              ),
                            );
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
                      icon: const Icon(Icons.arrow_back, color: Colors.black),
                      onPressed: () {
                        Navigator.pop(context);
                      },
                    ),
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
                            btnPurple: widget.btnPurple,
                          ),
                        ),
                      );
                    },
                  ),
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
                    Text(
                      'Gestión de Citas',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: widget.textDark,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ==================== CALENDARIO ====================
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
                        children: [
                          Text(
                            'Calendario de Citas',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: widget.textDark,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TableCalendar(
                            firstDay: DateTime.utc(2024, 1, 1),
                            lastDay: DateTime.utc(2026, 12, 31),
                            focusedDay: _focusedDay,
                            selectedDayPredicate: (day) =>
                                isSameDay(_selectedDay, day),
                            onDaySelected: (selectedDay, focusedDay) {
                              setState(() {
                                _selectedDay = selectedDay;
                                _focusedDay = focusedDay;
                                _updateSelectedDateAppointments();
                              });
                            },
                            onPageChanged: (focusedDay) {
                              _focusedDay = focusedDay;
                            },
                            calendarStyle: CalendarStyle(
                              todayDecoration: BoxDecoration(
                                color: widget.btnPurple.withValues(alpha: 0.3),
                                shape: BoxShape.circle,
                              ),
                              selectedDecoration: BoxDecoration(
                                color: widget.btnPurple,
                                shape: BoxShape.circle,
                              ),
                              markersMaxCount: 1,
                              markerDecoration: BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                            headerStyle: HeaderStyle(
                              formatButtonDecoration: BoxDecoration(
                                color: widget.btnPurple,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              formatButtonTextStyle:
                                  const TextStyle(color: Colors.white),
                            ),
                            eventLoader: _getAppointmentsForDay,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ==================== CITAS DEL DÍA SELECCIONADO ====================
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: Colors.blue.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Citas para ${DateFormat('dd/MM/yyyy').format(_selectedDay)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: widget.textDark,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (selectedDateAppointments.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(16.0),
                              child: Text(
                                'No hay citas para este día',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            )
                          else
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: selectedDateAppointments.length,
                              itemBuilder: (context, index) {
                                final apt = selectedDateAppointments[index];
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: _getStatusColor(apt.status),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                apt.title,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 11,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              Text(
                                                '${DateFormat('HH:mm').format(apt.dateTime)} - ${_capitalizeName(apt.status)}',
                                                style: const TextStyle(
                                                  fontSize: 9,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.more_vert,
                                              size: 18),
                                          onPressed: () =>
                                              _showAppointmentMenu(apt),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ==================== BÚSQUEDA AVANZADA ====================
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
                              if (searchTitleController.text.isNotEmpty ||
                                  searchUserIdController.text.isNotEmpty ||
                                  selectedStatusFilter != 'Todos')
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

                          // Búsqueda por título
                          TextField(
                            controller: searchTitleController,
                            decoration: InputDecoration(
                              hintText: 'Buscar por título...',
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

                          // Búsqueda por usuario
                          TextField(
                            controller: searchUserIdController,
                            decoration: InputDecoration(
                              hintText: 'Buscar por usuario ID...',
                              prefixIcon: const Icon(Icons.person, size: 18),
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

                          // Filtro por estado
                          DropdownButtonFormField<String>(
                            value: selectedStatusFilter,
                            decoration: InputDecoration(
                              labelText: 'Filtrar por estado',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              prefixIcon:
                                  const Icon(Icons.check_circle, size: 18),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                            ),
                            items: statusOptions
                                .map((status) => DropdownMenuItem(
                                      value: status,
                                      child: Text(
                                        status == 'Todos'
                                            ? 'Todos'
                                            : _capitalizeName(status),
                                      ),
                                    ))
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                selectedStatusFilter = value ?? 'Todos';
                                _filterAppointments();
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ==================== BOTÓN NUEVA CITA ====================
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: widget.btnPurple,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15))),
                        onPressed: () => _showAppointmentForm(),
                        child: const Text('+ Nueva cita',
                            style:
                                TextStyle(color: Colors.white, fontSize: 11)),
                      ),
                    ),
                    const SizedBox(height: 15),

                    // ==================== TABLA DE CITAS ====================
                    Text(
                      'Todas las Citas (${filteredAppointments.length})',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: widget.textDark),
                    ),
                    const SizedBox(height: 10),

                    if (isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20.0),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (filteredAppointments.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Text(
                            searchTitleController.text.isEmpty &&
                                    searchUserIdController.text.isEmpty &&
                                    selectedStatusFilter == 'Todos'
                                ? 'No hay citas registradas'
                                : 'No se encontraron citas con los filtros seleccionados',
                            style: const TextStyle(
                                fontSize: 14, color: Colors.grey),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    else ...[
                      _buildTableHeader(widget.itemCardBg),
                      const SizedBox(height: 5),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredAppointments.length,
                        itemBuilder: (context, index) {
                          final appointment = filteredAppointments[index];
                          final bgColor = index % 2 == 0
                              ? widget.bgLightMenu
                              : widget.itemCardBg;
                          return _buildCitaItem(
                            appointment: appointment,
                            bgColor: bgColor,
                            onMenuTap: () => _showAppointmentMenu(appointment),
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

  // ==================== WIDGETS ====================

  Widget _buildTableHeader(Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        children: [
          Expanded(
              flex: 20,
              child: Text('Título',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.black))),
          Expanded(
              flex: 20,
              child: Text('Usuario',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.black))),
          Expanded(
              flex: 25,
              child: Text('Fecha y Hora',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.black))),
          Expanded(
              flex: 20,
              child: Text('Estado',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.black))),
          Expanded(
              flex: 15,
              child: Text('Opciones',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.black))),
        ],
      ),
    );
  }

  Widget _buildCitaItem({
    required Appointment appointment,
    required Color bgColor,
    required VoidCallback onMenuTap,
  }) {
    final shortUserId = appointment.userId.substring(0, 8);
    final formattedDateTime =
        DateFormat('dd/MM HH:mm').format(appointment.dateTime);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: _getStatusColor(appointment.status),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 20,
              child: Text(
                appointment.title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
            Expanded(
              flex: 20,
              child: Text(
                shortUserId,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
              ),
            ),
            Expanded(
              flex: 25,
              child: Text(
                formattedDateTime,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
              ),
            ),
            Expanded(
              flex: 20,
              child: Text(
                _capitalizeName(appointment.status),
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
              ),
            ),
            Expanded(
              flex: 15,
              child: Center(
                child: IconButton(
                  icon: const Icon(Icons.more_vert,
                      color: Colors.black, size: 18),
                  onPressed: onMenuTap,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
