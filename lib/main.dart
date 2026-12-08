
// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/core.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/change_password_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/home_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = AuthProvider();
  // 401 -> sesión ya borrada por el interceptor: volver al Login.
  AuthEvents.onUnauthorized = () {
    navigatorKey.currentState?.popUntil((r) => r.isFirst);
    auth.forceLogout();
  };
  auth.init();
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider<CatalogosProvider>(create: (_) => CatalogosProvider()),
    ],
    child: const App(),
  ));
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Facturación Electrónica',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: Consumer<AuthProvider>(
        builder: (context, a, _) {
          if (!a.ready) return const Scaffold(body: Loading());
          if (!a.loggedIn) return const LoginScreen();
          if (a.mustChange) return const ChangePasswordScreen(forced: true);
          return const HomeShell();
        },
      ),
    );
  }
}
