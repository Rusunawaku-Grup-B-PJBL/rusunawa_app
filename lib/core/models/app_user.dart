class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.nim,
    required this.email,
    required this.phone,
    required this.role,
  });

  final int id;
  final String name;
  final String nim;
  final String email;
  final String phone;
  final String role;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! num) {
      throw const FormatException('Data pengguna dari server tidak valid.');
    }

    return AppUser(
      id: id.toInt(),
      name: json['name'] as String? ?? '',
      nim: json['nim'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      role: json['role'] as String? ?? '',
    );
  }
}
