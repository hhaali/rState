enum UserRole { guest, buyer, agent, owner, admin }

UserRole userRoleFromString(String? s) {
  switch ((s ?? '').toLowerCase()) {
    case 'buyer':
    case 'renter':
      return UserRole.buyer;
    case 'agent':
    case 'broker':
      return UserRole.agent;
    case 'owner':
    case 'landlord':
      return UserRole.owner;
    case 'admin':
      return UserRole.admin;
    default:
      return UserRole.guest;
  }
}

class UserMe {
  final String id;
  final String username;
  final UserRole role;

  UserMe({required this.id, required this.username, required this.role});

  factory UserMe.fromJson(Map<String, dynamic> json) {
    return UserMe(
      id: json['id']?.toString() ?? '',
      username: (json['username'] ?? json['email'] ?? '').toString(),
      role: userRoleFromString(json['role']?.toString()),
    );
  }
}
