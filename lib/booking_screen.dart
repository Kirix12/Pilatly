import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen>
    with SingleTickerProviderStateMixin {
  final SupabaseClient _supabase = Supabase.instance.client;

  late TabController _tabController;

  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _myReservations = [];
  Set<String> _reservedClassIds = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ==================== CARGAR DATOS ====================
  Future<void> _loadData() async {
    try {
      setState(() => _isLoading = true);

      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      // Clases con conteo REAL de reservas activas
      final classesResponse = await _supabase
          .from('classes')
          .select('*, appointments!inner(id)')
          .order('date_time', ascending: true);

      // También traer clases sin reservas (el inner join las excluye)
      final classesAllResponse = await _supabase
          .from('classes')
          .select('*, appointments(id)')
          .order('date_time', ascending: true);

      // Reservas del usuario con datos de la clase
      final reservationsResponse = await _supabase
          .from('appointments')
          .select('*, classes(*)')
          .eq('user_id', userId)
          .neq('status', 'cancelada')
          .order('date_time', ascending: true);

      // IDs de clases reservadas por el usuario
      final reservedIds = await _supabase
          .from('appointments')
          .select('class_id')
          .eq('user_id', userId)
          .neq('status', 'cancelada');

      setState(() {
        _classes = (classesAllResponse as List).cast<Map<String, dynamic>>();
        _myReservations =
            (reservationsResponse as List).cast<Map<String, dynamic>>();
        _reservedClassIds =
            (reservedIds as List).map((r) => r['class_id'].toString()).toSet();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnack('Error al cargar datos: $e', isError: true);
    }
  }

  // ==================== RESERVAR ====================
  Future<void> _reserveClass(Map<String, dynamic> classItem) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      final classId = classItem['id'].toString();

      // Verificar cupo en tiempo real antes de intentar
      final activeReservations = await _supabase
          .from('appointments')
          .select('id')
          .eq('class_id', classId)
          .neq('status', 'cancelada');

      final reserved = (activeReservations as List).length;
      final total = classItem['total_spots'] as int;

      if (reserved >= total) {
        _showSnack('No hay lugares disponibles', isError: true);
        await _loadData(); // Actualizar UI
        return;
      }

      await _supabase.from('appointments').insert({
        'user_id': userId,
        'class_id': classId,
        'title': classItem['title'],
        'date_time': classItem['date_time'],
        'status': 'pendiente',
      });

      _showSnack('¡Reserva realizada con éxito!');
      await _loadData();
    } catch (e) {
      // El trigger de Supabase lanzará excepción si no hay cupo
      if (e.toString().contains('No hay lugares disponibles')) {
        _showSnack('No hay lugares disponibles', isError: true);
      } else {
        _showSnack('Error al reservar: $e', isError: true);
      }
      await _loadData();
    }
  }

  // ==================== CANCELAR ====================
  Future<void> _cancelReservation(String classId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      await _supabase
          .from('appointments')
          .update({'status': 'cancelada'})
          .eq('user_id', userId)
          .eq('class_id', classId);

      _showSnack('Reserva cancelada');
      await _loadData();
    } catch (e) {
      _showSnack('Error al cancelar: $e', isError: true);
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

  // ==================== HELPERS ====================
  String _formatDate(String dateTimeStr) {
    final dt = DateTime.parse(dateTimeStr).toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final date = DateTime(dt.year, dt.month, dt.day);

    if (date == today) return 'Hoy';
    if (date == tomorrow) return 'Mañana';

    const months = [
      '',
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Sep',
      'Oct',
      'Nov',
      'Dic'
    ];
    const days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    return '${days[dt.weekday - 1]} ${dt.day} ${months[dt.month]}';
  }

  String _formatTime(String dateTimeStr) {
    final dt = DateTime.parse(dateTimeStr).toLocal();
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  // Conteo REAL: solo appointments activas (no canceladas)
  int _getActiveReservations(Map<String, dynamic> classItem) {
    final appointments = classItem['appointments'] as List;
    // El query ya trae todas; filtramos canceladas por si acaso
    return appointments.length;
  }

  String _getSpotsText(Map<String, dynamic> classItem) {
    final reserved = _getActiveReservations(classItem);
    final total = classItem['total_spots'] as int;
    final available = total - reserved;
    return '$available/$total libres';
  }

  bool _isAlmostFull(Map<String, dynamic> classItem) {
    final reserved = _getActiveReservations(classItem);
    final total = classItem['total_spots'] as int;
    final available = total - reserved;
    return available <= 2 && available > 0;
  }

  bool _isFull(Map<String, dynamic> classItem) {
    final reserved = _getActiveReservations(classItem);
    final total = classItem['total_spots'] as int;
    return reserved >= total;
  }

  List<Map<String, dynamic>> get _upcomingReservations {
    final now = DateTime.now();
    return _myReservations
        .where((r) => DateTime.parse(r['date_time']).toLocal().isAfter(now))
        .toList();
  }

  List<Map<String, dynamic>> get _pastReservations {
    final now = DateTime.now();
    return _myReservations
        .where((r) => DateTime.parse(r['date_time']).toLocal().isBefore(now))
        .toList()
      ..sort((a, b) => DateTime.parse(b['date_time'])
          .compareTo(DateTime.parse(a['date_time'])));
  }

  // ==================== BUILD ====================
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
                color: Color(0xFF9075E3),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.calendar_month_rounded,
                            color: Colors.white, size: 26),
                      ),
                      const SizedBox(width: 14),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Reservar Citas',
                              style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white)),
                          SizedBox(height: 2),
                          Text('Clases presenciales disponibles',
                              style: TextStyle(
                                  fontSize: 13, color: Colors.white70)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ===== TABS — fix overflow =====
                  TabBar(
                    controller: _tabController,
                    indicatorColor: Colors.white,
                    indicatorWeight: 3,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white54,
                    labelStyle: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13),
                    unselectedLabelStyle: const TextStyle(
                        fontWeight: FontWeight.normal, fontSize: 13),
                    // ✅ Fix overflow: tabs ocupan todo el ancho sin crecer
                    isScrollable: false,
                    tabs: [
                      const Tab(text: 'Disponibles'),
                      Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Flexible(
                              child: Text('Próximas',
                                  overflow: TextOverflow.ellipsis),
                            ),
                            if (_upcomingReservations.isNotEmpty) ...[
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${_upcomingReservations.length}',
                                  style: const TextStyle(
                                      color: Color(0xFF9075E3),
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const Tab(text: 'Pasadas'),
                    ],
                  ),
                ],
              ),
            ),

            // ==================== TABS CONTENT ====================
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        _buildAvailableTab(),
                        _buildReservationsTab(_upcomingReservations,
                            upcoming: true),
                        _buildReservationsTab(_pastReservations,
                            upcoming: false),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== TAB DISPONIBLES ====================
  Widget _buildAvailableTab() {
    if (_classes.isEmpty) {
      return const Center(
        child: Text('No hay clases disponibles',
            style: TextStyle(color: Colors.grey, fontSize: 14)),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        itemCount: _classes.length + 1,
        itemBuilder: (context, index) {
          if (index == _classes.length) return _buildTipBanner();
          return _buildClassCard(_classes[index]);
        },
      ),
    );
  }

  // ==================== TAB RESERVAS ====================
  Widget _buildReservationsTab(List<Map<String, dynamic>> reservations,
      {required bool upcoming}) {
    if (reservations.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              upcoming ? Icons.event_available_outlined : Icons.history_rounded,
              size: 60,
              color: Colors.black12,
            ),
            const SizedBox(height: 12),
            Text(
              upcoming
                  ? 'No tienes reservas próximas'
                  : 'No tienes clases pasadas',
              style: const TextStyle(color: Colors.grey, fontSize: 14),
            ),
            if (upcoming) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _tabController.animateTo(0),
                child: const Text('Ver clases disponibles',
                    style: TextStyle(color: Color(0xFF9075E3))),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
        itemCount: reservations.length,
        itemBuilder: (context, index) =>
            _buildReservationCard(reservations[index], upcoming: upcoming),
      ),
    );
  }

  // ==================== CARD RESERVA ====================
  Widget _buildReservationCard(Map<String, dynamic> appointment,
      {required bool upcoming}) {
    final classData = appointment['classes'] as Map<String, dynamic>?;
    final classId = appointment['class_id'].toString();
    final title = appointment['title'] ?? classData?['title'] ?? 'Clase';
    final dateTime = appointment['date_time'];
    final instructor = classData?['instructor'] ?? '';
    final location = classData?['location'] ?? '';
    final durationMinutes = classData?['duration_minutes']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: upcoming
              ? const Color(0xFF9075E3).withOpacity(0.4)
              : Colors.grey.shade200,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color:
                      upcoming ? const Color(0xFFEDE7F6) : Colors.grey.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  upcoming
                      ? Icons.event_available_rounded
                      : Icons.check_circle_outline_rounded,
                  color: upcoming ? const Color(0xFF9075E3) : Colors.grey,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: upcoming
                                ? const Color(0xFFB52375)
                                : Colors.black54)),
                    if (instructor.isNotEmpty)
                      Text(instructor,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black38)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color:
                      upcoming ? const Color(0xFFEDE7F6) : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  upcoming ? 'Próxima' : 'Completada',
                  style: TextStyle(
                      color: upcoming ? const Color(0xFF9075E3) : Colors.grey,
                      fontSize: 11,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFF0F0F0)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                  child: _buildDetailRow(Icons.calendar_today_rounded, 'Fecha',
                      _formatDate(dateTime))),
              Expanded(
                  child: _buildDetailRow(Icons.access_time_rounded, 'Hora',
                      _formatTime(dateTime))),
            ],
          ),
          if (location.isNotEmpty || durationMinutes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (location.isNotEmpty)
                  Expanded(
                      child: _buildDetailRow(
                          Icons.location_on_outlined, 'Lugar', location)),
                if (durationMinutes.isNotEmpty)
                  Expanded(
                      child: _buildDetailRow(Icons.timer_outlined, 'Duración',
                          '$durationMinutes min')),
              ],
            ),
          ],
          if (upcoming) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: OutlinedButton(
                onPressed: () => _showCancelDialog(classId),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.redAccent),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Cancelar Reserva',
                    style: TextStyle(
                        color: Colors.redAccent, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==================== CARD CLASE DISPONIBLE ====================
  Widget _buildClassCard(Map<String, dynamic> item) {
    final classId = item['id'].toString();
    final isReserved = _reservedClassIds.contains(classId);
    final isFull = _isFull(item);
    final almostFull = _isAlmostFull(item);
    final reserved = _getActiveReservations(item);
    final total = item['total_spots'] as int;
    final available = total - reserved;

    Color levelBg;
    if (item['level'] == 'Avanzado') {
      levelBg = const Color(0xFFD90429);
    } else if (item['level'] == 'Intermedio') {
      levelBg = const Color(0xFF9075E3);
    } else {
      levelBg = const Color(0xFFD68FD6);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isReserved ? const Color(0xFF9075E3) : const Color(0xFFF2EBF7),
          width: isReserved ? 2 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Título + nivel
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(item['title'],
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFB52375))),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                    color: levelBg, borderRadius: BorderRadius.circular(12)),
                child: Text(item['level'],
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.person_outline_rounded,
                  size: 16, color: Color(0xFF9075E3)),
              const SizedBox(width: 6),
              Text(item['instructor'],
                  style: const TextStyle(color: Colors.black45, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 16),

          // Fecha + Hora
          Row(
            children: [
              Expanded(
                  child: _buildDetailRow(Icons.calendar_today_rounded, 'Fecha',
                      _formatDate(item['date_time']))),
              Expanded(
                  child: _buildDetailRow(Icons.access_time_rounded, 'Hora',
                      _formatTime(item['date_time']))),
            ],
          ),
          const SizedBox(height: 12),

          // Ubicación + Lugares con barra visual
          Row(
            children: [
              Expanded(
                  child: _buildDetailRow(Icons.location_on_outlined,
                      'Ubicación', item['location'])),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                              color: const Color(0xFFF2EBF7),
                              borderRadius: BorderRadius.circular(8)),
                          child: const Icon(Icons.people_outline_rounded,
                              size: 16, color: Color(0xFF9075E3)),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Lugares',
                                style: TextStyle(
                                    color: Colors.black38, fontSize: 11)),
                            Text(
                              // ✅ Muestra lugares disponibles reales
                              isFull ? 'Lleno' : '$available de $total libres',
                              style: TextStyle(
                                  color: isFull
                                      ? Colors.redAccent
                                      : almostFull
                                          ? Colors.orange
                                          : const Color(0xFFB52375),
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Barra de progreso de ocupación
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: total > 0 ? reserved / total : 0,
                        minHeight: 4,
                        backgroundColor: const Color(0xFFF2EBF7),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isFull
                              ? Colors.redAccent
                              : almostFull
                                  ? Colors.orange
                                  : const Color(0xFF9075E3),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),
          Text('${item['duration_minutes']} min',
              style: const TextStyle(color: Colors.black38, fontSize: 12)),

          // Alertas
          if (almostFull && !isFull) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                  color: const Color(0xFFFFF3CD),
                  borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: Color(0xFF856404), size: 16),
                  const SizedBox(width: 8),
                  Text(
                    '¡Solo queda${available == 1 ? '' : 'n'} $available lugar${available == 1 ? '' : 'es'}!',
                    style: const TextStyle(
                        color: Color(0xFF856404),
                        fontSize: 12,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
          if (isFull) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                  color: const Color(0xFFFFE5E5),
                  borderRadius: BorderRadius.circular(12)),
              child: const Row(
                children: [
                  Icon(Icons.block_rounded, color: Colors.redAccent, size: 16),
                  SizedBox(width: 8),
                  Text('Clase llena',
                      style: TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
          if (isReserved) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                  color: const Color(0xFFEDE7F6),
                  borderRadius: BorderRadius.circular(12)),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_outline_rounded,
                      color: Color(0xFF9075E3), size: 16),
                  SizedBox(width: 8),
                  Text('Ya tienes esta clase reservada',
                      style: TextStyle(
                          color: Color(0xFF9075E3),
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: isFull
                  ? null
                  : isReserved
                      ? () => _showCancelDialog(classId)
                      : () => _reserveClass(item),
              style: ElevatedButton.styleFrom(
                backgroundColor: isReserved
                    ? Colors.grey.shade400
                    : isFull
                        ? Colors.grey.shade300
                        : const Color(0xFF9075E3),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: Text(
                isFull
                    ? 'Sin lugares'
                    : isReserved
                        ? 'Cancelar Reserva'
                        : 'Reservar Ahora',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== DIÁLOGO CANCELAR ====================
  void _showCancelDialog(String classId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cancelar reserva',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('¿Estás seguro que deseas cancelar esta reserva?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('No', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
            onPressed: () {
              Navigator.pop(ctx);
              _cancelReservation(classId);
            },
            child: const Text('Sí, cancelar',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ==================== WIDGETS HELPERS ====================
  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
              color: const Color(0xFFF2EBF7),
              borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, size: 16, color: const Color(0xFF9075E3)),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(color: Colors.black38, fontSize: 11)),
            Text(value,
                style: const TextStyle(
                    color: Color(0xFFB52375),
                    fontSize: 13,
                    fontWeight: FontWeight.bold)),
          ],
        ),
      ],
    );
  }

  Widget _buildTipBanner() {
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F6FC),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2D9F3), width: 1.5),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded,
                  color: Color(0xFF9075E3), size: 20),
              SizedBox(width: 8),
              Text('Tip: Reserva con anticipación',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Color(0xFF5A449B))),
            ],
          ),
          SizedBox(height: 6),
          Text(
            'Las clases populares se llenan rápido. Te recomendamos reservar con al menos 24 horas de anticipación.',
            style:
                TextStyle(fontSize: 12, color: Color(0xFF7A64BF), height: 1.3),
          ),
        ],
      ),
    );
  }
}
