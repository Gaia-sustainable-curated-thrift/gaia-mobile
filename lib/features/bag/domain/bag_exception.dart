/// Kesalahan bag dengan pesan yang siap ditampilkan ke pengguna.
class BagException implements Exception {
  const BagException(this.message);
  final String message;
  @override
  String toString() => message;
}
