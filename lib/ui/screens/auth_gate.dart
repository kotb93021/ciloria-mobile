import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/irritation_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/points_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/routine_provider.dart';
import '../../providers/routine_safety_provider.dart';
import '../../providers/scan_provider.dart';
import '../../core/services/notification_service.dart';
import '../../providers/care_course_provider.dart';
import '../../providers/treatment_course_provider.dart';
import '../theme.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _syncedToken;

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final profileProvider = context.watch<ProfileProvider>();
    final l10n = context.l10n;

    _syncProfileIfNeeded(authProvider, profileProvider, l10n);

    if (!authProvider.isInitialized) {
      return _LoadingScaffold(message: l10n.loadingDefault);
    }

    if (!authProvider.isAuthenticated) {
      return const LoginScreen();
    }

    if (profileProvider.isCheckingProfile || !profileProvider.isProfileChecked) {
      return _LoadingScaffold(message: l10n.authLoadingProfile);
    }

    // A network/server error while checking is NOT the same as the server
    // confirming "no profile" — don't bounce an existing user back into
    // onboarding just because of a dropped connection or a 5xx blip.
    if (profileProvider.profileCheckFailed) {
      return _ProfileCheckErrorScaffold(
        message: profileProvider.errorMessage ?? l10n.errorCheckProfileFailed,
        retryLabel: l10n.homeRetry,
        onRetry: () {
          final token = authProvider.token;
          if (token != null) {
            final languageCode =
                context.read<LanguageProvider>().locale.languageCode;
            profileProvider.checkProfile(token, languageCode: languageCode);
          }
        },
      );
    }

    if (!profileProvider.hasProfile) {
      return const OnboardingScreen();
    }

    return const HomeScreen();
  }

  void _syncProfileIfNeeded(
    AuthProvider authProvider,
    ProfileProvider profileProvider,
    AppLocalizations l10n,
  ) {
    final token = authProvider.token;
    final languageCode = context.read<LanguageProvider>().locale.languageCode;

    if (!authProvider.isAuthenticated) {
      if (_syncedToken != null || profileProvider.isProfileChecked) {
        _syncedToken = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          profileProvider.reset();
          context.read<RoutineProvider>().reset();
          context.read<ScanProvider>().reset();
          context.read<IrritationProvider>().reset();
          context.read<RoutineSafetyProvider>().reset();
          context.read<PointsProvider>().clearForLogout();
        });
      }
      return;
    }

    if (token != null &&
        token != _syncedToken &&
        !profileProvider.isCheckingProfile) {
      _syncedToken = token;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await profileProvider.checkProfile(
          token,
          languageCode: languageCode,
        );
        if (!mounted) {
          return;
        }
        await profileProvider.loadSubscription(authProvider.userId);
        if (!mounted) {
          return;
        }
        await context
            .read<TreatmentCourseProvider>()
            .load(authProvider.userId);
        if (!mounted) {
          return;
        }
        await context.read<CareCourseProvider>().load(
              authProvider.userId,
              token: authProvider.token,
              languageCode:
                  context.read<LanguageProvider>().locale.languageCode,
              countryCode: authProvider.countryCode,
            );
        if (!mounted) {
          return;
        }
        await context.read<IrritationProvider>().load(authProvider.userId);
        if (!mounted) {
          return;
        }
        await context
            .read<RoutineSafetyProvider>()
            .bindUser(authProvider.userId);
        if (!mounted) {
          return;
        }
        if (token.isNotEmpty) {
          await profileProvider.syncSubscriptionFromServer(
            token: token,
            languageCode: languageCode,
          );
        }
        if (!mounted) {
          return;
        }
        await NotificationService.instance.syncBirthdayFromProfile(
          profile: profileProvider.profile,
          languageCode: languageCode,
          firstName: authProvider.displayFirstName,
          countryCode: authProvider.countryCode,
        );
        if (!mounted) {
          return;
        }
        // Refreshes the routine/tip reminder copy with her real name once
        // it's known after login (app bootstrap runs before authentication,
        // when the name isn't available yet).
        await NotificationService.instance.syncLanguage(
          languageCode,
          countryCode: authProvider.countryCode,
          firstName: authProvider.displayFirstName,
        );
        if (!mounted) {
          return;
        }
        final uid = authProvider.userId;
        if (token.isNotEmpty &&
            uid != null &&
            profileProvider.hasProfile) {
          await context.read<PointsProvider>().bootstrap(
            token: token,
            userId: uid,
          );
        }
        if (!mounted) {
          return;
        }
        final error = profileProvider.errorMessage;
        final statusCode = profileProvider.errorStatusCode;
        if (error != null &&
            l10n.isUnauthorizedError(error, statusCode: statusCode)) {
          await authProvider.logout();
          profileProvider.reset();
          if (mounted) {
            context.read<RoutineProvider>().reset();
            context.read<ScanProvider>().reset();
            context.read<IrritationProvider>().reset();
            context.read<RoutineSafetyProvider>().reset();
          }
          _syncedToken = null;
        }
      });
    }
  }
}

class _ProfileCheckErrorScaffold extends StatelessWidget {
  const _ProfileCheckErrorScaffold({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: SeraColors.spacingLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wifi_off_rounded,
                size: 48,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: SeraColors.spacingMd),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: SeraColors.spacingMd),
              FilledButton(
                onPressed: onRetry,
                child: Text(retryLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingScaffold extends StatelessWidget {
  const _LoadingScaffold({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            if (message != null) ...[
              const SizedBox(height: SeraColors.spacingMd),
              Text(
                message!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
