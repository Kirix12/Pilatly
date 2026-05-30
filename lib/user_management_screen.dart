import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile_model.dart';
import 'panel_principal_screen.dart';
import 'appointments_screen.dart';
import 'admin_profile_screen.dart';
import 'exercises_screen.dart';

class UserProfile {
  final String id;
  final String username;
  final String email;
  final String createdAt;
  final int activeAppointments;

  UserProfile({
    required this.id,
    required this.username,
    required this.email,
    required this.createdAt,
    required this.activeAppointments,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final appointments = (json['appointments'] as List? ?? []);
    return UserProfile(
      id: json['id'] ?? '',
      username: json['username'] ?? 'Sin nombre',
      email: json['email'] ?? 'Sin email',
      createdAt: json['created_at'].toString().substring(0, 10),
      activeAppointments: appointments.length,
    );
  }
}

class UserManagementScreen extends StatefulWidget {
  final Color textDark;
  final Color bgLightMenu;
  final Color itemCardBg;
  final Color btnPurple;

  const UserManagementScreen({
    super.key,
    required this.textDark,
    required this.bgLightMenu,
    required this.itemCardBg,
    required this.btnPurple,
  });

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  late final SupabaseClient supabase;
  List<UserProfile> allUsers = [];
  List<UserProfile> filteredUsers = [];
  bool isLoading = true;

  // Controllers para búsqueda avanzada
  final TextEditingController searchNameController = TextEditingController();
  final TextEditingController searchEmailController = TextEditingController();
  String selectedAppointmentsFilter = 'Todos';
  final List<String> appointmentFilters = ['Todos', '0', '1', '2', '3+'];

  @override
  void initState() {
    super.initState();
    supabase = Supabase.instance.client;
    _loadUsers();
    searchNameController.addListener(_filterUsers);
    searchEmailController.addListener(_filterUsers);
  }

  @override
  void dispose() {
    searchNameController.dispose();
    searchEmailController.dispose();
    super.dispose();
  }

  // ==================== CARGAR USUARIOS ====================
  Future<void> _loadUsers() async {
    try {
      setState(() => isLoading = true);

      final response = await supabase
          .from('profiles')
          .select('*, appointments(id)')
          .order('created_at', ascending: false);

      setState(() {
        allUsers = (response as List)
            .map((json) => UserProfile.fromJson(json))
            .toList();
        filteredUsers = allUsers;
        isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar usuarios: $e')),
        );
      }
      setState(() => isLoading = false);
    }
  }

  // ==================== FILTRAR USUARIOS ====================
  void _filterUsers() {
    final queryName = searchNameController.text.toLowerCase();
    final queryEmail = searchEmailController.text.toLowerCase();

    setState(() {
      filteredUsers = allUsers.where((user) {
        final matchesName = queryName.isEmpty ||
            user.username.toLowerCase().contains(queryName);

        final matchesEmail =
            queryEmail.isEmpty || user.email.toLowerCase().contains(queryEmail);

        bool matchesAppointments = true;
        if (selectedAppointmentsFilter != 'Todos') {
          if (selectedAppointmentsFilter == '3+') {
            matchesAppointments = user.activeAppointments >= 3;
          } else {
            final filterValue = int.parse(selectedAppointmentsFilter);
            matchesAppointments = user.activeAppointments == filterValue;
          }
        }

        return matchesName && matchesEmail && matchesAppointments;
      }).toList();
    });
  }

  // ==================== LIMPIAR FILTROS ====================
  void _clearFilters() {
    setState(() {
      searchNameController.clear();
      searchEmailController.clear();
      selectedAppointmentsFilter = 'Todos';
      filteredUsers = allUsers;
    });
  }

  // ==================== CREAR USUARIO ====================
  void _showCreateUserDialog() {
    final usernameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> submit() async {
              if (!formKey.currentState!.validate()) return;
              setDialogState(() => isLoading = true);

              try {
                final authResponse = await supabase.auth.signUp(
                  email: emailCtrl.text.trim(),
                  password: passwordCtrl.text.trim(),
                  data: {'username': usernameCtrl.text.trim()},
                );

                final newUserId = authResponse.user?.id;
                if (newUserId == null) throw Exception('Error creando usuario');

                await supabase.from('profiles').upsert({
                  'id': newUserId,
                  'username': usernameCtrl.text.trim(),
                  'email': emailCtrl.text.trim(),
                });

                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  _loadUsers();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✓ Usuario creado exitosamente'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                setDialogState(() => isLoading = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            }

            return AlertDialog(
              title: Text(
                'Nuevo Usuario',
                style: TextStyle(
                    color: widget.textDark, fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: usernameCtrl,
                        decoration: _inputDecoration(
                            'Nombre de usuario', Icons.person_outline),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Ingresa un nombre'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: _inputDecoration(
                            'Correo electrónico', Icons.email_outlined),
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Correo no válido'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: passwordCtrl,
                        obscureText: true,
                        decoration:
                            _inputDecoration('Contraseña', Icons.lock_outline),
                        validator: (v) => (v == null || v.length < 6)
                            ? 'Mínimo 6 caracteres'
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isLoading ? null : () => Navigator.of(ctx).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.btnPurple,
                  ),
                  onPressed: isLoading ? null : submit,
                  child: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Crear',
                          style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==================== EDITAR USUARIO ====================
  void _showEditUserDialog(UserProfile user) {
    final usernameCtrl = TextEditingController(text: user.username);
    final emailCtrl = TextEditingController(text: user.email);
    final formKey = GlobalKey<FormState>();
    bool isLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> submit() async {
              if (!formKey.currentState!.validate()) return;
              setDialogState(() => isLoading = true);

              try {
                await supabase.from('profiles').update({
                  'username': usernameCtrl.text.trim(),
                  'email': emailCtrl.text.trim(),
                }).eq('id', user.id);

                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  _loadUsers();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✓ Usuario actualizado'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                setDialogState(() => isLoading = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            }

            return AlertDialog(
              title: Text(
                'Editar Usuario',
                style: TextStyle(
                    color: widget.textDark, fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: usernameCtrl,
                        decoration: _inputDecoration(
                            'Nombre de usuario', Icons.person_outline),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Ingresa un nombre'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: _inputDecoration(
                            'Correo electrónico', Icons.email_outlined),
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Correo no válido'
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isLoading ? null : () => Navigator.of(ctx).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.btnPurple,
                  ),
                  onPressed: isLoading ? null : submit,
                  child: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Actualizar',
                          style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==================== ELIMINAR USUARIO ====================
  Future<void> _deleteUser(String userId) async {
    try {
      await supabase.from('profiles').delete().eq('id', userId);

      _loadUsers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Usuario eliminado'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al eliminar: $e')),
        );
      }
    }
  }

  // ==================== MOSTRAR MENÚ DE OPCIONES ====================
  void _showUserMenu(UserProfile user) {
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
                _showEditUserDialog(user);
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
                    title: const Text('¿Eliminar usuario?'),
                    content: Text(
                        '¿Estás seguro de que quieres eliminar a "${user.username}"?'),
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
                          _deleteUser(user.id);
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

  InputDecoration _inputDecoration(String label, IconData icon) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      );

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
                        const Icon(Icons.accessibility_new,
                            color: Colors.black, size: 28),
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
                                          btnPurple: widget.btnPurple)));
                            }),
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
                    Text('Gestión de Usuarios',
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: widget.textDark)),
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
                              if (searchNameController.text.isNotEmpty ||
                                  searchEmailController.text.isNotEmpty ||
                                  selectedAppointmentsFilter != 'Todos')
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

                          // Búsqueda por email
                          TextField(
                            controller: searchEmailController,
                            decoration: InputDecoration(
                              hintText: 'Buscar por email...',
                              prefixIcon: const Icon(Icons.email, size: 18),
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

                          // Filtro por citas
                          DropdownButtonFormField<String>(
                            value: selectedAppointmentsFilter,
                            decoration: InputDecoration(
                              labelText: 'Filtrar por citas',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              prefixIcon:
                                  const Icon(Icons.calendar_today, size: 18),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                            ),
                            items: appointmentFilters
                                .map((filter) => DropdownMenuItem(
                                      value: filter,
                                      child: Text(
                                          filter == '3+' ? '3 o más' : filter),
                                    ))
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                selectedAppointmentsFilter = value ?? 'Todos';
                                _filterUsers();
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Botón agregar usuario
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: widget.btnPurple,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15))),
                        onPressed: _showCreateUserDialog,
                        child: const Text('+ Nuevo usuario',
                            style:
                                TextStyle(color: Colors.white, fontSize: 11)),
                      ),
                    ),
                    const SizedBox(height: 15),

                    // ==================== TABLA DE USUARIOS ====================
                    if (isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20.0),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (filteredUsers.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Text(
                            searchNameController.text.isEmpty &&
                                    searchEmailController.text.isEmpty &&
                                    selectedAppointmentsFilter == 'Todos'
                                ? 'No hay usuarios disponibles'
                                : 'No se encontraron usuarios con los filtros seleccionados',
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
                        filteredUsers.length,
                        (index) {
                          final user = filteredUsers[index];
                          return _buildUserItem(
                            user,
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
              flex: 20,
              child: Text('Usuario',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
          Expanded(
              flex: 30,
              child: Text('Email',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
          Expanded(
              flex: 15,
              child: Text('Citas',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
          Expanded(
              flex: 20,
              child: Text('Fecha',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
          Expanded(
              flex: 15,
              child: Text('Editar',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Widget _buildUserItem(UserProfile user, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(25)),
        child: Row(
          children: [
            Expanded(
              flex: 20,
              child: Text(
                user.username,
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
              flex: 30,
              child: Text(
                user.email,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              flex: 15,
              child: Text(
                user.activeAppointments.toString(),
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              flex: 20,
              child: Text(
                user.createdAt,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              flex: 15,
              child: GestureDetector(
                onTap: () => _showUserMenu(user),
                child: const Icon(Icons.more_vert, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
