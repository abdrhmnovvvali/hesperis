import '../controllers/session_controller.dart';
import 'jwt_subject.dart';

/// Reads our user id (the access token's `sub`).
typedef UserIdReader = String? Function();

/// Our user id from the current session token (rewarded ads' `user_id`).
String? sessionUserId() => jwtSubject(SessionController.accessToken);
