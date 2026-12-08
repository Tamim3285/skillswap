import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'demo/demo_store.dart';
import 'models/app_user.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_shell.dart';
import 'screens/profile_edit_screen.dart';
import 'services/auth_service.dart';
import 'services/db_service.dart';
import 'supabase_config.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Object? setupError;
  if (!DemoStore.enabled) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
      );
    } catch (e) {
      setupError = e;
    }
  }
  runApp(SkillSwapApp(setupError: setupError));
}

class SkillSwapApp extends StatefulWidget {
  final Object? setupError;
  const SkillSwapApp({super.key, this.setupError});

  @override
  State<SkillSwapApp> createState() => _SkillSwapAppState();
}

class _SkillSwapAppState extends State<SkillSwapApp> {
  void _startDemo() => setState(() => DemoStore.enabled = true);

  @override
  Widget build(BuildContext context) {
    final demo = DemoStore.enabled;
    return MaterialApp(
      title: 'SkillSwap',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) => demo
          ? Banner(
              message: 'DEMO',
              location: BannerLocation.topEnd,
              color: AppColors.amber,
              textStyle: const TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w900,
                  fontSize: 11),
              child: child!,
            )
          : child!,
      home: demo || widget.setupError == null
          ? const AuthGate()
          : _SetupErrorScreen(
              error: widget.setupError!, onTryDemo: _startDemo),
    );
  }
}

/// Decides what to show: login, profile setup, or the main app.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String?>(
      stream: AuthService.instance.uidChanges(),
      builder: (context, authSnap) {
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const _Splash();
        }
        final uid = authSnap.data;
        if (uid == null) return const LoginScreen();

        return StreamBuilder<AppUser?>(
          key: ValueKey(uid),
          stream: DbService.instance.userStream(uid),
          builder: (context, userSnap) {
            if (userSnap.hasError) {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Could not load your profile.\n${userSnap.error}',
                            textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: AuthService.instance.signOut,
                          child: const Text('Log out'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            if (!userSnap.hasData &&
                userSnap.connectionState == ConnectionState.waiting) {
              return const _Splash();
            }
            final profile = userSnap.data ??
                AppUser(
                  uid: uid,
                  name: AuthService.instance.currentDisplayName,
                  email: AuthService.instance.currentEmail,
                );
            if (!profile.isProfileComplete) {
              return ProfileEditScreen(user: profile, isOnboarding: true);
            }
            return HomeShell(me: profile);
          },
        );
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _SetupErrorScreen extends StatelessWidget {
  final Object error;
  final VoidCallback onTryDemo;
  const _SetupErrorScreen({required this.error, required this.onTryDemo});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 56, color: AppColors.purple),
              const SizedBox(height: 16),
              Text('Could not connect to Supabase',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text(
                'Check SUPABASE_URL and SUPABASE_KEY in '
                'lib/supabase_config.dart, then restart the app.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text('$error',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 24),
              SizedBox(
                width: 260,
                child: FilledButton(
                  onPressed: onTryDemo,
                  child: const Text('Try demo mode'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
