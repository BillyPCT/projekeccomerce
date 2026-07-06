class UserModel {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? photoUrl;
  final int totalOrders;
  final int totalFavorites;
  final int points;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.photoUrl,
    this.totalOrders = 0,
    this.totalFavorites = 0,
    this.points = 0,
  });

  factory UserModel.fromMap(String id, Map<String, dynamic> map) {
    return UserModel(
      id: id,
      name: (map['name'] ?? map['fullName'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      phone: map['phone']?.toString(),
      photoUrl: map['photoUrl']?.toString(),
      totalOrders: (map['totalOrders'] ?? map['orders'] ?? 0) as int,
      totalFavorites: (map['totalFavorites'] ?? map['favorites'] ?? 0) as int,
      points: (map['points'] ?? 0) as int,
    );
  }
}