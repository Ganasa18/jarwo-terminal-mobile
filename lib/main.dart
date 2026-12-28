import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/app.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/credential/credential_repository_impl.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final client = TerminalCubit(const CredentialRepositoryImpl());
  runApp(JarwoApp(client: client));
  unawaited(client.restore());
}
