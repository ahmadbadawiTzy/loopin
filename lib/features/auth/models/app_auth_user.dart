/// Model identitas pengguna autentikasi aktif di Loopin
class AppAuthUser {
  final String uid;
  final String email;

  const AppAuthUser({required this.uid, required this.email});

  String get id => uid;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppAuthUser &&
          runtimeType == other.runtimeType &&
          uid == other.uid;

  @override
  int get hashCode => uid.hashCode;
}
