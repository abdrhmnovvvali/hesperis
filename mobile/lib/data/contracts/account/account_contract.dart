abstract interface class AccountContract {
  /// Deletes the server account. No-op when this install never signed in.
  /// Throws when the server can't be reached, so local data is kept.
  Future<void> deleteRemote();
}
