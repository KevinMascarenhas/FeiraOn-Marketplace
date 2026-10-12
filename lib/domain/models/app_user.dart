/// Papel do usuário no marketplace.
enum UserRole {
  customer, // cliente comprador
  seller, // lojista / feirante
  admin; // administração do FeiraOn

  static UserRole fromName(String? value) => UserRole.values.firstWhere(
        (role) => role.name == value,
        orElse: () => UserRole.customer,
      );
}

/// Perfil do usuário — coleção `users/{uid}` (o id é o uid do Firebase Auth).
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.photoUrl,
    this.role = UserRole.customer,
    this.storeId,
    this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? photoUrl;
  final UserRole role;

  /// Preenchido apenas para lojistas: a loja que o usuário administra.
  final String? storeId;
  final DateTime? createdAt;

  bool get isSeller => role == UserRole.seller;

  factory AppUser.fromMap(String id, Map<String, dynamic> map) => AppUser(
        id: id,
        name: map['name'] as String? ?? '',
        email: map['email'] as String? ?? '',
        phone: map['phone'] as String?,
        photoUrl: map['photoUrl'] as String?,
        role: UserRole.fromName(map['role'] as String?),
        storeId: map['storeId'] as String?,
        createdAt: map['createdAt'] as DateTime?,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'phone': phone,
        'photoUrl': photoUrl,
        'role': role.name,
        'storeId': storeId,
        'createdAt': createdAt,
      };

  AppUser copyWith({
    String? name,
    String? phone,
    String? photoUrl,
    UserRole? role,
    String? storeId,
  }) =>
      AppUser(
        id: id,
        name: name ?? this.name,
        email: email,
        phone: phone ?? this.phone,
        photoUrl: photoUrl ?? this.photoUrl,
        role: role ?? this.role,
        storeId: storeId ?? this.storeId,
        createdAt: createdAt,
      );
}
