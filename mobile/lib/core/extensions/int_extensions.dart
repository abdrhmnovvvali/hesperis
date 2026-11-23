extension IntExtensions on int? {
  bool get isSuccess => this != null && this! >= 200 && this! < 300;
  bool get isUnauthorized => this == 401;
}
