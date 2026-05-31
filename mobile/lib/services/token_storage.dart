/// Session token storage (in-memory, no native plugins — avoids E:/C: build issues).
/// User stays logged in until app is closed; reopen requires login again.
class TokenStorage {
  static String? _token;

  Future<void> write(String token) async {
    _token = token;
  }

  Future<String?> read() async => _token;

  Future<void> delete() async {
    _token = null;
  }
}
