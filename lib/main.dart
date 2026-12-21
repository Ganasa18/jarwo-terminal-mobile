import 'dart:async';
import 'package:flutter/material.dart';
import 'app.dart';
import 'modules/sessions/controllers/terminal_cubit.dart';
import 'infrastructure/credential_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final client = TerminalCubit(const SecureCredentialStore());
  runApp(JarwoApp(client: client));
  unawaited(client.restore());
}
