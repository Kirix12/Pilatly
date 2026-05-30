class UserProfile {
  final String id;
  final String username;
  final String createdAt;
  final int activeAppointments;

  UserProfile({
    required this.id,
    required this.username,
    required this.createdAt,
    required this.activeAppointments,
  });

  factory UserProfile.fromJson(
      Map<String, dynamic> json, int appointmentCount) {
    return UserProfile(
      id: json['id'],
      username: json['username'] ?? 'Sin nombre',
      createdAt: (json['created_at'] as String).substring(0, 10),
      activeAppointments: appointmentCount,
    );
  }
}
