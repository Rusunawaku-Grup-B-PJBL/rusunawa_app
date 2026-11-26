import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'app.dart';
import 'core/network/api_client.dart';
import 'features/auth/session_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  const secureStorage = FlutterSecureStorage();
  final api = ApiClient(storage: secureStorage);
  final session = SessionController(repository: api);

  runApp(RusunawaApp(session: session, housing: api));
}
