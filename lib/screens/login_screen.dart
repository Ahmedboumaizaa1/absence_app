import 'package:flutter/material.dart';

import '../app.dart';
import '../models/models.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _demoPassword = 'demo123';

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _signIn(List<AppUser> users) {
    final email = _emailController.text.trim().toLowerCase();
    AppUser? user;
    for (final candidate in users) {
      if (demoEmailFor(candidate) == email) {
        user = candidate;
        break;
      }
    }
    if (user == null || _passwordController.text != _demoPassword) {
      setState(() {
        _errorMessage = 'Adresse e-mail ou mot de passe incorrect.';
      });
      return;
    }
    StoreScope.of(context).login(user);
  }

  @override
  Widget build(BuildContext context) {
    final users = StoreScope.of(context).users;
    final wide = MediaQuery.sizeOf(context).width >= 860;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final verticalPadding = wide ? 48.0 : 32.0;
            final minHeight = constraints.hasBoundedHeight
                ? (constraints.maxHeight - verticalPadding)
                    .clamp(0.0, double.infinity)
                : 0.0;
            return SingleChildScrollView(
              padding: EdgeInsets.all(wide ? 24 : 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1040),
                    child: wide
                        ? Row(
                            children: [
                              Expanded(
                                  child: _brandPanel(context, compact: false)),
                              const SizedBox(width: 20),
                              Expanded(child: _loginPanel(context, users)),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _brandPanel(context, compact: true),
                              const SizedBox(height: 16),
                              _loginPanel(context, users),
                            ],
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _brandPanel(BuildContext context, {required bool compact}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 22 : 36),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF211A62), Color(0xFF5146D8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(Icons.fact_check_rounded,
                size: 30, color: Colors.white),
          ),
          const SizedBox(height: 17),
          const Text(
            'CAMPUS PULSE',
            style: TextStyle(
              color: Color(0xFFFFB6A3),
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Assiduité',
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 30 : 38,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Le suivi des présences, en toute simplicité.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 16,
              height: 1.5,
            ),
          ),
          if (!compact) ...[
            const SizedBox(height: 34),
            _feature(
                Icons.calendar_month_rounded, 'Emploi du temps centralisé'),
            const SizedBox(height: 16),
            _feature(Icons.fact_check_outlined, 'Suivi clair des présences'),
            const SizedBox(height: 16),
            _feature(Icons.shield_outlined, 'Un espace adapté à chaque profil'),
          ],
          if (!compact) ...[
            const SizedBox(height: 34),
            Text(
              'ESPACE UNIVERSITAIRE',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ],
          if (compact) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                Icon(Icons.verified_user_outlined,
                    color: Colors.white.withValues(alpha: 0.9), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Une plateforme pensée pour votre établissement',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _feature(IconData icon, String label) => Row(
        children: [
          Icon(icon, size: 20, color: Colors.white.withValues(alpha: 0.92)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.94),
                fontSize: 14,
              ),
            ),
          ),
        ],
      );

  Widget _loginPanel(BuildContext context, List<AppUser> users) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 3,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Connexion',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Connectez-vous à votre espace universitaire.',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              TextFormField(
                key: const ValueKey('login-email'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Adresse e-mail',
                  hintText: 'nom@demo.assiduite.tn',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey('login-password'),
                controller: _passwordController,
                obscureText: _obscurePassword,
                onFieldSubmitted: (_) => _signIn(users),
                decoration: InputDecoration(
                  labelText: 'Mot de passe',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword
                        ? 'Afficher le mot de passe'
                        : 'Masquer le mot de passe',
                    onPressed: () => setState(
                      () => _obscurePassword = !_obscurePassword,
                    ),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  key: const ValueKey('login-error'),
                  style: TextStyle(color: colorScheme.error),
                ),
              ],
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: () => _signIn(users),
                icon: const Icon(Icons.login_rounded),
                label: const Text('Se connecter'),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 18, color: colorScheme.primary),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Mode démonstration : adresse e-mail d’un compte et mot de passe $_demoPassword. Exemple : amine.gharbi@demo.assiduite.tn.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurface,
                              height: 1.45,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
