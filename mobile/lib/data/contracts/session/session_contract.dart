abstract interface class SessionContract {
  bool get hasSession;

  /// Makes sure this install has server tokens, creating an anonymous
  /// account on first use. Returns false when offline / server down.
  Future<bool> ensureSession();
}
