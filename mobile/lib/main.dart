import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/api_client.dart';
import 'core/catalog_api.dart';
import 'core/token_store.dart';
import 'state/auth_controller.dart';
import 'state/library_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
  ));

  final tokens = TokenStore();
  final api = ApiClient(tokens);
  final auth = AuthController(api, tokens);
  final catalog = CatalogApi(api);

  // Give the splash animation a moment, then restore the session.
  Future.delayed(const Duration(milliseconds: 1300), auth.bootstrap);

  runApp(MultiProvider(
    providers: [
      Provider.value(value: api),
      Provider.value(value: catalog),
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider(create: (_) => LibraryController(catalog)),
    ],
    child: const TbtApp(),
  ));
}
