/// OS notification permission, reduced to what the app acts on.
enum PushPermission {
  granted,

  /// Never asked: requesting shows the OS prompt.
  notDetermined,

  /// Refused. iOS never prompts again (Settings only); Android 13+ may.
  denied,
}

enum PushPlatform { ios, android }

/// `type` of a push payload's `data`.
enum PushType { morning, evening, moon, retrograde }
