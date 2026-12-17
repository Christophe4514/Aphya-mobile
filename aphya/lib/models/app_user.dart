import 'user_role.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.role,
    required this.name,
    required this.firstName,
    this.email = '',
    this.phone = '',
    this.photo = '',
    this.isApproved = true,
    this.bloodType = '',
    this.gender = '',
    this.twoFactor = false,
  });

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
    id: j['id'] as int,
    role: UserRole.fromCode(j['role'] as String?),
    name: (j['name'] ?? '') as String,
    firstName: (j['first_name'] ?? '') as String,
    email: (j['email'] ?? '') as String,
    phone: (j['phone'] ?? '') as String,
    photo: (j['photo'] ?? '') as String,
    isApproved: (j['is_approved'] ?? true) as bool,
    bloodType: (j['blood_type'] ?? '') as String,
    gender: (j['gender'] ?? '') as String,
    twoFactor: (j['two_factor'] ?? false) as bool,
  );

  final int id;
  final UserRole role;
  final String name;
  final String firstName;
  final String email;
  final String phone;
  final String photo;
  final bool isApproved;
  final String bloodType;
  final String gender;
  final bool twoFactor;

  bool get isFemale => gender == 'F';

  String get initials {
    final parts = name
        .replaceFirst(RegExp(r'^Dr\s+'), '')
        .trim()
        .split(RegExp(r'\s+'));
    final letters = parts
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return letters.isEmpty ? 'A' : letters;
  }
}
