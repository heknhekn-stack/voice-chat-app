class AppUser {
  final String id;
  final String name;
  final String? email;
  final String? photoURL;
  final bool isOnline;
  final DateTime? lastOnline;
  final List<String>? fcmTokens;

  AppUser({
    required this.id,
    required this.name,
    this.email,
    this.photoURL,
    this.isOnline = false,
    this.lastOnline,
    this.fcmTokens,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'photoURL': photoURL,
        'isOnline': isOnline,
        'lastOnline': lastOnline?.toIso8601String(),
        'fcmTokens': fcmTokens,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'],
        name: json['name'],
        email: json['email'],
        photoURL: json['photoURL'],
        isOnline: json['isOnline'] ?? false,
        lastOnline: json['lastOnline'] != null
            ? DateTime.parse(json['lastOnline'])
            : null,
        fcmTokens: json['fcmTokens'] != null
            ? List<String>.from(json['fcmTokens'])
            : null,
      );
}