import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/notification_service.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../utils/routine_windows.dart';
import '../theme.dart';

class RoutineNotificationsToggle extends StatefulWidget {
  const RoutineNotificationsToggle({super.key});

  @override
  State<RoutineNotificationsToggle> createState() =>
      _RoutineNotificationsToggleState();
}

class _RoutineNotificationsToggleState
    extends State<RoutineNotificationsToggle> {
  bool _enabled = true;
  bool _loading = true;
  bool _busy = false;
  String? _gapError;
  TimeOfDay _morning = const TimeOfDay(
    hour: NotificationService.defaultMorningHour,
    minute: NotificationService.defaultMorningMinute,
  );
  TimeOfDay _evening = const TimeOfDay(
    hour: NotificationService.defaultEveningHour,
    minute: NotificationService.defaultEveningMinute,
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final service = NotificationService.instance;
    final enabled = await service.areRoutineRemindersEnabled();
    final morning = await service.getMorningTime();
    final evening = await service.getEveningTime();
    if (!mounted) {
      return;
    }
    setState(() {
      _enabled = enabled;
      _morning = morning;
      _evening = evening;
      _loading = false;
    });
  }

  String _languageCode() =>
      context.read<LanguageProvider>().locale.languageCode;

  Future<void> _onChanged(bool value) async {
    if (_busy) {
      return;
    }

    setState(() {
      _busy = true;
      _enabled = value;
    });

    final l10n = context.l10n;
    final ok = await NotificationService.instance.setRoutineRemindersEnabled(
      enabled: value,
      languageCode: _languageCode(),
    );

    if (!mounted) {
      return;
    }

    if (!ok && value) {
      setState(() {
        _enabled = false;
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.profileNotificationsDenied)),
      );
      return;
    }

    setState(() => _busy = false);
  }

  Future<void> _pickMorning() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _morning,
    );
    if (picked == null || !mounted) {
      return;
    }
    if (!isValidRoutineWindowPair(picked, _evening)) {
      setState(() => _gapError = context.l10n.routineWindowGapTooShort);
      return;
    }
    setState(() {
      _morning = picked;
      _gapError = null;
    });
    await _saveTimes();
  }

  Future<void> _pickEvening() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _evening,
    );
    if (picked == null || !mounted) {
      return;
    }
    if (!isValidRoutineWindowPair(_morning, picked)) {
      setState(() => _gapError = context.l10n.routineWindowGapTooShort);
      return;
    }
    setState(() {
      _evening = picked;
      _gapError = null;
    });
    await _saveTimes();
  }

  Future<void> _saveTimes() async {
    if (!isValidRoutineWindowPair(_morning, _evening)) {
      setState(() => _gapError = context.l10n.routineWindowGapTooShort);
      return;
    }
    setState(() {
      _busy = true;
      _gapError = null;
    });
    final ok = await NotificationService.instance.updateRoutineTimes(
      morning: _morning,
      evening: _evening,
      languageCode: _languageCode(),
    );
    if (!mounted) {
      return;
    }
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.profileNotificationsDenied)),
      );
    }
    setState(() => _busy = false);
  }

  String _formatTime(BuildContext context, TimeOfDay time) {
    return MaterialLocalizations.of(context).formatTimeOfDay(time);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SeraColors.spacingSm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: SeraColors.spacingSm,
            ),
            secondary: const _SageIconBadge(
              icon: Icons.notifications_active_outlined,
            ),
            title: Text(
              l10n.profileNotificationsTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary,
              ),
            ),
            subtitle: Text(
              l10n.profileNotificationsSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            value: _enabled,
            onChanged: (_loading || _busy) ? null : _onChanged,
          ),
          if (_enabled && !_loading) ...[
            const Divider(height: 1),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: SeraColors.spacingSm + 4,
              ),
              leading: const _SageIconBadge(icon: Icons.wb_sunny_outlined),
              title: Text(l10n.profileNotificationMorningTime),
              trailing: Text(
                _formatTime(context, _morning),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.secondary,
                ),
              ),
              onTap: _busy ? null : _pickMorning,
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: SeraColors.spacingSm + 4,
              ),
              leading: const _SageIconBadge(icon: Icons.nights_stay_outlined),
              title: Text(l10n.profileNotificationEveningTime),
              trailing: Text(
                _formatTime(context, _evening),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.secondary,
                ),
              ),
              onTap: _busy ? null : _pickEvening,
            ),
            if (_gapError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  SeraColors.spacingSm + 4,
                  0,
                  SeraColors.spacingSm + 4,
                  SeraColors.spacingSm,
                ),
                child: Text(
                  _gapError!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: SeraColors.warningAmberText,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _SageIconBadge extends StatelessWidget {
  const _SageIconBadge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: SeraColors.sageGreen,
        borderRadius: BorderRadius.circular(SeraColors.radiusSm),
      ),
      child: Icon(icon, color: SeraColors.surfaceWhite, size: 22),
    );
  }
}
