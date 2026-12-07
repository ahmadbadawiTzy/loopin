/// Hierarki AppException terpusat untuk memetakan kegagalan teknis ke pesan ramah pengguna (AI.md H-03)
sealed class AppException implements Exception {
  final String message;
  final String? code;

  const AppException(this.message, {this.code});

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  const NetworkException([
    super.message =
        'Koneksi internet bermasalah. Periksa jaringan Anda dan coba lagi.',
    String? code,
  ]) : super(code: code);
}

class AuthException extends AppException {
  const AuthException(super.message, {super.code});
}

class PermissionException extends AppException {
  const PermissionException([
    super.message =
        'Akses ditolak. Anda tidak memiliki izin untuk melakukan tindakan ini.',
    String? code,
  ]) : super(code: code);
}

class ValidationException extends AppException {
  const ValidationException(super.message, {super.code});
}

class StorageException extends AppException {
  const StorageException([
    super.message =
        'Gagal memproses file foto. Pastikan ukuran file di bawah 5 MB.',
    String? code,
  ]) : super(code: code);
}

class NotFoundException extends AppException {
  const NotFoundException([
    super.message = 'Data yang diminta tidak ditemukan atau telah dihapus.',
    String? code,
  ]) : super(code: code);
}

class ServerException extends AppException {
  const ServerException([
    super.message =
        'Terjadi kesalahan pada sistem. Silakan coba beberapa saat lagi.',
    String? code,
  ]) : super(code: code);
}
