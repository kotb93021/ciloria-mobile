import 'dart:io';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../data/local_user_data.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/avatar_provider.dart';
import '../../providers/irritation_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/points_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/routine_provider.dart';
import '../../providers/routine_safety_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../../providers/scan_provider.dart';
import '../../providers/care_course_provider.dart';
import '../../providers/treatment_course_provider.dart';
import '../theme.dart';
import '../widgets/delete_account_dialog.dart';
import '../widgets/profile_language_row.dart';
import '../widgets/routine_notifications_toggle.dart';
import '../widgets/routine_safety_status_chip.dart';
import 'my_points_screen.dart';
import 'rewards_screen.dart';
import 'routine_safety_screen.dart';
import 'scan_history_screen.dart';
import 'subscription_screen.dart';
import 'support_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    final ciloria = context.sera;

    final authProvider = context.watch<AuthProvider>();

    final profileProvider = context.watch<ProfileProvider>();

    final profile = profileProvider.profile;
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            SeraColors.spacingMd,

            SeraColors.spacingSm,

            SeraColors.spacingMd,

            SeraColors.spacingLg,
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,

            children: [
              _ProfileHeaderCard(
                displayName: authProvider.displayFirstName.isNotEmpty
                    ? authProvider.displayFirstName
                    : (authProvider.fullName?.trim().isNotEmpty == true
                        ? authProvider.fullName!.trim()
                        : l10n.profileDefaultUser),
                email: authProvider.email ?? '',
                accountLabel: l10n.profileAccountSection,
                vipBadge: profileProvider.isVip ? l10n.profileVipBadge : null,
              ),

              const SizedBox(height: SeraColors.spacingLg),
              const ProfileLanguageRow(),
              const SizedBox(height: SeraColors.spacingSm),
              const RoutineNotificationsToggle(),
              const SizedBox(height: SeraColors.spacingSm),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.star_rounded,
                  color: colorScheme.primary,
                ),
                title: Text(l10n.myPointsTitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const MyPointsScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.card_giftcard_rounded,
                  color: colorScheme.primary,
                ),
                title: Text(l10n.rewardsTitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const RewardsScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.workspace_premium_outlined,
                  color: colorScheme.primary,
                ),
                title: Text(l10n.profileSubscriptionTitle),
                subtitle: Text(l10n.profileSubscriptionSubtitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SubscriptionScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.health_and_safety_outlined,
                  color: colorScheme.primary,
                ),
                title: Text(l10n.routineSafetyProfileEntry),
                subtitle: Text(l10n.routineSafetyProfileSubtitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const RoutineSafetyScreen(),
                    ),
                  );
                },
              ),
              Consumer2<RoutineSafetyProvider, IrritationProvider>(
                builder: (context, safety, irritation, _) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: SeraColors.spacingSm),
                    child: RoutineSafetyStatusChip(
                      state: safety.chipState(
                        hasIrritationFinding: irritation.topFinding != null,
                      ),
                      tipCount: safety.result.actionableTipCount,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const RoutineSafetyScreen(),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.history_rounded,
                  color: colorScheme.primary,
                ),
                title: Text(l10n.scanHistoryTitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ScanHistoryScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.support_agent_rounded,
                  color: colorScheme.primary,
                ),
                title: Text(l10n.supportTitle),
                subtitle: Text(l10n.supportSubtitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SupportScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: SeraColors.spacingLg),
              Text(
                l10n.profileSkinSection,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.primary,
                ),
                textAlign: TextAlign.start,
              ),

              const SizedBox(height: SeraColors.spacingSm + 2),

              _buildInfoCard(
                theme: theme,
                colorScheme: colorScheme,
                emoji: '🧴',
                title: l10n.profileSkinTypeTitle,
                value: l10n.skinTypeShort(profile?['skin_type']?.toString()),
              ),

              const SizedBox(height: SeraColors.spacingSm + 2),

              _buildInfoCard(
                theme: theme,
                colorScheme: colorScheme,
                emoji: '🛡️',
                title: l10n.profileSensitivityTitle,
                value: l10n.sensitivityLabel(
                  profile?['sensitivity_level']?.toString(),
                ),
              ),

              const SizedBox(height: SeraColors.spacingMd),
              Text(
                l10n.personalSuspectsTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.primary,
                ),
                textAlign: TextAlign.start,
              ),
              const SizedBox(height: SeraColors.spacingSm + 2),
              _PersonalSuspectsCard(l10n: l10n),
              const SizedBox(height: SeraColors.spacingSm),
              _IrritationScanAccuracyTip(l10n: l10n),

              const SizedBox(height: SeraColors.spacingSm + 2),

              _buildInfoCard(
                theme: theme,
                colorScheme: colorScheme,
                emoji: '🎂',
                title: l10n.profileAgeTitle,
                value: _formatBirthDate(
                  l10n,
                  profile?['birth_date'],
                  profile?['age_range']?.toString(),
                ),
              ),

              const SizedBox(height: SeraColors.spacingSm + 2),

              _buildInfoCard(
                theme: theme,
                colorScheme: colorScheme,
                emoji: '🔄',
                title: l10n.profileCycleLengthTitle,
                value: _formatDays(l10n, profile?['cycle_length']),
              ),

              const SizedBox(height: SeraColors.spacingSm + 2),

              _buildInfoCard(
                theme: theme,
                colorScheme: colorScheme,
                emoji: '💧',
                title: l10n.profilePeriodLengthTitle,
                value: _formatDays(l10n, profile?['period_length']),
              ),

              if (profile?['cycle_start_date'] != null) ...[
                const SizedBox(height: SeraColors.spacingSm + 2),

                _buildInfoCard(
                  theme: theme,
                  colorScheme: colorScheme,
                  emoji: '📅',
                  title: l10n.profileLastPeriodTitle,
                  value: profile!['cycle_start_date'].toString(),
                ),
              ],

              const SizedBox(height: SeraColors.spacingLg),

              FilledButton(
                onPressed: () => _openOnboarding(context),
                style: FilledButton.styleFrom(
                  backgroundColor: SeraColors.blushPinkDeep,
                  foregroundColor: SeraColors.onPrimary,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(l10n.profileUpdateSkin),
              ),

              const SizedBox(height: SeraColors.spacingLg),

              OutlinedButton.icon(
                onPressed: () => _confirmLogout(context, ciloria, l10n),
                icon: const Icon(Icons.logout_rounded),
                label: Text(l10n.profileLogout),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.onSurfaceVariant,
                  minimumSize: const Size.fromHeight(48),
                  side: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
              ),

              const SizedBox(height: SeraColors.spacingMd),

              // Clearly visible account-deletion entry (store policy).
              Semantics(
                button: true,
                label: l10n.semanticsDeleteAccount,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmDeleteAccount(context, l10n),
                  icon: Icon(
                    Icons.delete_forever_outlined,
                    color: ciloria.warningRedText,
                  ),
                  label: Text(
                    l10n.profileDeleteAccount,
                    softWrap: true,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ciloria.warningRedText,
                    minimumSize: const Size.fromHeight(48),
                    side: BorderSide(
                      color: ciloria.warningRedText.withValues(alpha: 0.55),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: SeraColors.spacingLg),
              const _ProfileAppVersionFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required ThemeData theme,
    required ColorScheme colorScheme,
    required String emoji,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SeraColors.spacingMd,
        vertical: SeraColors.spacingSm + 6,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        boxShadow: SeraColors.softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: SeraColors.sageGreen,
              borderRadius: BorderRadius.circular(SeraColors.radiusSm),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 20)),
          ),
          const SizedBox(width: SeraColors.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodySmall),
                const SizedBox(height: 2),
                Text(value, style: theme.textTheme.titleMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatBirthDate(
    AppLocalizations l10n,
    dynamic birthRaw,
    String? ageRange,
  ) {
    final parsed = DateTime.tryParse(birthRaw?.toString() ?? '');
    if (parsed != null) {
      final month = parsed.month.toString().padLeft(2, '0');
      final day = parsed.day.toString().padLeft(2, '0');
      return '${parsed.year}-$month-$day';
    }
    return l10n.ageRangeLabel(ageRange);
  }

  String _formatDays(AppLocalizations l10n, dynamic raw) {
    if (raw == null) {
      return '--';
    }
    final parsed = raw is int ? raw : int.tryParse(raw.toString());
    return l10n.daysUnit(parsed);
  }

  void _openOnboarding(BuildContext context) {
    context.read<ProfileProvider>().requestOnboarding();

    final userId = context.read<AuthProvider>().userId;

    context.read<RoutineProvider>().invalidateProfileRoutine(userId: userId);

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _confirmLogout(
    BuildContext context,
    SeraThemeExtension ciloria,
    AppLocalizations l10n,
  ) async {
    final shouldLogout = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.profileLogoutTitle),

          content: Text(
            l10n.profileLogoutConfirm,
            softWrap: true,
            maxLines: 3,
          ),

          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),

              child: Text(l10n.cancel),
            ),

            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),

              style: FilledButton.styleFrom(
                backgroundColor: ciloria.warningRedText,
              ),

              child: Text(l10n.profileLogout),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true && context.mounted) {
      await _logout(context);
    }
  }

  Future<void> _logout(BuildContext context) async {
    final navigator = Navigator.of(context);
    final points = context.read<PointsProvider>();
    final profile = context.read<ProfileProvider>();
    final routine = context.read<RoutineProvider>();
    final scan = context.read<ScanProvider>();
    final history = context.read<ScanHistoryProvider>();
    final irritation = context.read<IrritationProvider>();
    final safety = context.read<RoutineSafetyProvider>();
    final auth = context.read<AuthProvider>();

    await points.clearForLogout();
    await auth.logout();

    if (!context.mounted) {
      return;
    }

    profile.reset();
    routine.reset();
    scan.reset();
    history.reset();
    irritation.reset();
    safety.reset();

    navigator.popUntil((route) => route.isFirst);
  }

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    // Capture before deleteAccount() nulls the session.
    final userId = context.read<AuthProvider>().userId;
    final langCode =
        context.read<LanguageProvider>().locale.languageCode;

    final auth = context.read<AuthProvider>();
    final confirmed = await DeleteAccountDialog.show(
      context,
      onSubmit: (password) async {
        final ok = await auth.deleteAccount(
          password: password,
          languageCode: langCode,
        );
        if (ok) {
          return const DeleteAccountSubmitResult.success();
        }
        return DeleteAccountSubmitResult.failure(
          auth.errorMessage ?? l10n.deleteAccountError,
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await finishAccountDeletionLocalWipe(
        context,
        userId: userId,
      );
    }
  }
}

/// Post-delete local wipe + provider reset (testable entry point).
@visibleForTesting
Future<void> finishAccountDeletionLocalWipe(
  BuildContext context, {
  String? userId,
  Future<void> Function()? clearLocalData,
}) async {
  final navigator = Navigator.of(context);
  final lang = context.read<LanguageProvider>();
  final locale = lang.locale;

  final treatment = context.read<TreatmentCourseProvider>();
  final care = context.read<CareCourseProvider>();
  final profile = context.read<ProfileProvider>();
  final routine = context.read<RoutineProvider>();
  final scan = context.read<ScanProvider>();
  final history = context.read<ScanHistoryProvider>();
  final irritation = context.read<IrritationProvider>();
  final safety = context.read<RoutineSafetyProvider>();
  final points = context.read<PointsProvider>();

  // Wipe first so tests/mocks are not blocked by plugin-heavy cleanup.
  await (clearLocalData ?? LocalUserData.clearEverything)();
  try {
    await treatment.reset(userId: userId);
  } catch (_) {}
  try {
    await care.reset(userId: userId);
  } catch (_) {}
  await lang.setLocale(locale, forcePersist: true);

  if (!context.mounted) {
    return;
  }

  profile.reset();
  routine.reset();
  scan.reset();
  history.reset();
  irritation.reset();
  safety.reset();
  try {
    await points.clearForLogout();
  } catch (_) {}

  navigator.popUntil((route) => route.isFirst);
}

class _PersonalSuspectsCard extends StatelessWidget {
  const _PersonalSuspectsCard({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final suspects = context.watch<IrritationProvider>().suspectIngredients;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      decoration: BoxDecoration(
        color: SeraColors.creamSage.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(
          color: SeraColors.sageGreen.withValues(alpha: 0.3),
        ),
      ),
      child: suspects.isEmpty
          ? Text(
              l10n.personalSuspectsEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: SeraColors.textSecondary,
                height: 1.4,
              ),
            )
          : Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in suspects)
                  InputChip(
                    label: Text(name),
                    onDeleted: () {
                      context.read<IrritationProvider>().removeSuspect(name);
                    },
                    deleteIconColor: SeraColors.blushPinkDeep,
                    backgroundColor: SeraColors.blushPinkLight,
                    side: BorderSide(
                      color: SeraColors.primaryPink.withValues(alpha: 0.35),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _ProfileAppVersionFooter extends StatefulWidget {
  const _ProfileAppVersionFooter();

  @override
  State<_ProfileAppVersionFooter> createState() =>
      _ProfileAppVersionFooterState();
}

class _ProfileAppVersionFooterState extends State<_ProfileAppVersionFooter> {
  String? _label;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) {
        return;
      }
      final l10n = context.l10n;
      setState(() {
        _label = l10n.profileAppVersionLabel(info.version, info.buildNumber);
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _label = context.l10n.profileAppVersionLabel('1.1.0', '?');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = _label;
    if (text == null || text.isEmpty) {
      return const SizedBox.shrink();
    }
    return Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: SeraColors.textSecondary,
          ),
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({
    required this.displayName,
    required this.email,
    required this.accountLabel,
    this.vipBadge,
  });

  final String displayName;
  final String email;
  final String accountLabel;
  final String? vipBadge;

  Future<void> _openAvatarSheet(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final avatar = context.read<AvatarProvider>();
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                key: const Key('avatar_take_photo'),
                leading: const Icon(Icons.photo_camera_outlined),
                title: Text(l10n.profileAvatarTakePhoto),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  await avatar.pickFromCamera();
                },
              ),
              ListTile(
                key: const Key('avatar_choose_gallery'),
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(l10n.profileAvatarChooseGallery),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  await avatar.pickFromGallery();
                },
              ),
              if (avatar.hasAvatar)
                ListTile(
                  key: const Key('avatar_remove_photo'),
                  leading: Icon(
                    Icons.delete_outline,
                    color: Theme.of(sheetContext).colorScheme.error,
                  ),
                  title: Text(l10n.profileAvatarRemove),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await avatar.remove();
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAvatar({
    required ColorScheme colorScheme,
    required String? path,
    required String initials,
  }) {
    final borderColor = vipBadge != null
        ? SeraColors.vipGold
        : colorScheme.primary.withValues(alpha: 0.35);
    Widget child;
    if (path != null && File(path).existsSync()) {
      child = ClipOval(
        child: Image.file(
          File(path),
          width: 72,
          height: 72,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallbackAvatar(
            colorScheme: colorScheme,
            initials: initials,
          ),
        ),
      );
    } else {
      child = _fallbackAvatar(colorScheme: colorScheme, initials: initials);
    }
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colorScheme.surface,
        border: Border.all(color: borderColor, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }

  Widget _fallbackAvatar({
    required ColorScheme colorScheme,
    required String initials,
  }) {
    if (initials.isNotEmpty) {
      return Center(
        child: Text(
          initials,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: vipBadge != null
                ? SeraColors.vipGoldDeep
                : colorScheme.primary,
          ),
        ),
      );
    }
    return Icon(
      vipBadge != null
          ? Icons.workspace_premium_rounded
          : Icons.person_outline_rounded,
      size: 38,
      color: vipBadge != null
          ? SeraColors.vipGoldDeep
          : colorScheme.primary,
    );
  }

  String _initialsFrom(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      final s = parts.first;
      return s.substring(0, s.length >= 2 ? 2 : 1).toUpperCase();
    }
    return ('${parts.first[0]}${parts.last[0]}').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final ciloria = theme.extension<SeraThemeExtension>()!;
    final avatar = context.watch<AvatarProvider>();
    final initials = _initialsFrom(displayName);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('profile_header_tap'),
        borderRadius: BorderRadius.circular(SeraColors.radiusLg),
        onTap: () => _openAvatarSheet(context),
        child: Ink(
          padding: const EdgeInsets.all(SeraColors.spacingLg),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [colorScheme.primaryContainer, ciloria.cardFill],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(SeraColors.radiusLg),
            boxShadow: SeraColors.cardShadow,
          ),
          child: Row(
            children: [
              _buildAvatar(
                colorScheme: colorScheme,
                path: avatar.avatarPath,
                initials: initials,
              ),
              const SizedBox(width: SeraColors.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(accountLabel, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text(
                      displayName,
                      key: const Key('profile_header_name'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      email,
                      key: const Key('profile_header_email_detail'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SeraColors.textSecondary,
                      ),
                    ),
                    if (vipBadge != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              SeraColors.vipGold,
                              SeraColors.primaryPink,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(
                            SeraColors.radiusButton,
                          ),
                        ),
                        child: Text(
                          vipBadge!,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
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

class _IrritationScanAccuracyTip extends StatelessWidget {
  const _IrritationScanAccuracyTip({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final shelf = context.watch<RoutineProvider>().productsList;
    final history = context.watch<ScanHistoryProvider>().items;
    final show = context.watch<IrritationProvider>().scanAccuracyTipVisible(
          shelfProducts: shelf,
          scanHistory: history,
        );
    if (!show) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SeraColors.spacingSm + 2),
      decoration: BoxDecoration(
        color: SeraColors.blushPinkLight.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(SeraColors.radiusSm),
        border: Border.all(
          color: SeraColors.primaryPink.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.document_scanner_outlined,
            size: 18,
            color: SeraColors.blushPinkDeep,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.irritationScanAccuracyTip,
              style: theme.textTheme.bodySmall?.copyWith(
                color: SeraColors.textBody,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
