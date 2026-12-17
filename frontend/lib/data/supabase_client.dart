import 'dart:io' show HttpException, SocketException, TlsException;
import 'dart:async';
import 'package:http/http.dart' show ClientException;
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}

Future<void> initializeSupabase() async {
  if (!SupabaseConfig.isConfigured) {
    throw StateError(
      'SUPABASE_URL et SUPABASE_PUBLISHABLE_KEY sont requis. '
      'Lance Flutter avec --dart-define-from-file=.env.',
    );
  }
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
}

SupabaseClient get supabase => Supabase.instance.client;

bool isConnectionError(Object error) =>
    error is SocketException ||
    error is HttpException ||
    error is TlsException ||
    error is ClientException ||
    error is TimeoutException ||
    error is AuthRetryableFetchException;

bool isSessionError(Object error) =>
    error is AuthException ||
    error is PostgrestException && error.code == 'PGRST301';

String serviceError(Object error) {
  if (isConnectionError(error)) {
    return 'Connexion au serveur impossible. Vérifiez le Wi-Fi ou les données mobiles.';
  }
  if (isSessionError(error)) {
    return 'Session expirée. Reconnectez-vous.';
  }
  if (error is PostgrestException) {
    return 'Données indisponibles (Supabase ${error.code ?? 'REST'}).';
  }
  return 'Impossible de lire les données (${error.runtimeType}).';
}
