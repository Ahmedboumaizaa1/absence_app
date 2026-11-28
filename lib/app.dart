import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'data/local_app_repository.dart';
import 'data/store.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';

/// Expose le [AppStore] à tout l'arbre de widgets et le reconstruit à chaque changement.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child})
      : super(notifier: store);

  static AppStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

class AbsenceApp extends StatefulWidget {
  const AbsenceApp({super.key});

  @override
  State<AbsenceApp> createState() => _AbsenceAppState();
}

class _AbsenceAppState extends State<AbsenceApp> {
  late Future<AppStore> _storeFuture;

  @override
  void initState() {
    super.initState();
    _storeFuture = _loadStore();
  }

  Future<AppStore> _loadStore() =>
      AppStore.load(SharedPreferencesAppDataRepository());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppStore>(
      future: _storeFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return MaterialApp(
            title: 'Assiduité',
            theme: buildTheme(),
            darkTheme: buildDarkTheme(),
            themeMode: ThemeMode.system,
            home: _StartupError(
              message: snapshot.error.toString(),
              onRetry: () => setState(() => _storeFuture = _loadStore()),
            ),
          );
        }
        final store = snapshot.data;
        if (store == null) {
          return MaterialApp(
            title: 'Assiduité',
            theme: buildTheme(),
            darkTheme: buildDarkTheme(),
            themeMode: ThemeMode.system,
            home: const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        return StoreScope(
          store: store,
          child: MaterialApp(
            title: 'Assiduité',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(),
            darkTheme: buildDarkTheme(),
            themeMode: ThemeMode.system,
            builder: (context, child) {
              final error = StoreScope.of(context).persistenceError;
              return Column(
                children: [
                  if (error != null)
                    MaterialBanner(
                      content: Text('Erreur de sauvegarde locale : $error'),
                      actions: [
                        TextButton(
                          onPressed: store.retryPersistence,
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  Expanded(child: child ?? const SizedBox.shrink()),
                ],
              );
            },
            home: const _Root(),
          ),
        );
      },
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 40),
                const SizedBox(height: 12),
                const Text('Impossible de charger les données locales.'),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onRetry,
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
      );
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final user = StoreScope.of(context).current;
    return user == null
        ? const LoginScreen()
        : HomeShell(key: ValueKey(user.id));
  }
}
