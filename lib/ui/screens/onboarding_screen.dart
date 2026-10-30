import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

import 'package:provider/provider.dart';

import '../../core/services/notification_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/points_provider.dart';
import '../../providers/profile_provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/skin_type_result.dart';
import '../theme.dart';
import '../widgets/sera_snackbar.dart';
import 'skin_type_choice_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();

  int _currentStep = 0;

  String? _selectedSkinType;

  bool? _isSensitive;

  DateTime? _birthDate;

  int _cycleLength = 28;

  int _periodLength = 5;

  DateTime? _lastCycleDate;

  final _cycleLengthController = TextEditingController(text: '28');

  final _periodLengthController = TextEditingController(text: '5');

  @override
  void dispose() {
    _pageController.dispose();

    _cycleLengthController.dispose();

    _periodLengthController.dispose();

    super.dispose();
  }

  Future<void> _pickLastCycleDate() async {
    final l10n = context.l10n;

    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,

      locale: Localizations.localeOf(context),

      initialDate: _lastCycleDate ?? now,

      firstDate: now.subtract(const Duration(days: 365)),

      lastDate: now,

      helpText: l10n.onboardingLastPeriodHelp,
    );

    if (picked != null) {
      setState(() => _lastCycleDate = picked);
    }
  }

  Future<void> _pickBirthDate() async {
    final l10n = context.l10n;
    final now = DateTime.now();
    final initial = _birthDate ?? DateTime(now.year - 22, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      locale: Localizations.localeOf(context),
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1950),
      lastDate: now,
      helpText: l10n.onboardingBirthDateLabel,
    );
    if (picked != null) {
      setState(() => _birthDate = picked);
    }
  }

  void _goToStep(int step) {
    _pageController.animateToPage(
      step,

      duration: const Duration(milliseconds: 320),

      curve: Curves.easeInOut,
    );

    setState(() => _currentStep = step);
  }

  void _handleNext() {
    if (_currentStep == 0 && _selectedSkinType == null) {
      SeraSnackBar.showInfo(context, context.l10n.onboardingPickAnswer);

      return;
    }

    if (_currentStep == 1 && _isSensitive == null) {
      SeraSnackBar.showInfo(context, context.l10n.onboardingPickAnswer);

      return;
    }

    if (_currentStep == 2 && _birthDate == null) {
      SeraSnackBar.showInfo(context, context.l10n.onboardingBirthDateRequired);

      return;
    }

    if (_currentStep < 3) {
      _goToStep(_currentStep + 1);

      return;
    }

    _submitProfile();
  }

  Future<void> _submitProfile() async {
    final l10n = context.l10n;

    final cycleLength = int.tryParse(_cycleLengthController.text.trim());

    final periodLength = int.tryParse(_periodLengthController.text.trim());

    if (cycleLength == null || cycleLength < 20 || cycleLength > 45) {
      _showMessage(l10n.onboardingCycleLengthInvalid);

      return;
    }

    if (periodLength == null || periodLength < 2 || periodLength > 10) {
      _showMessage(l10n.onboardingPeriodLengthInvalid);

      return;
    }

    if (_lastCycleDate == null) {
      _showMessage(l10n.onboardingLastPeriodRequired);

      return;
    }

    final authProvider = context.read<AuthProvider>();

    final profileProvider = context.read<ProfileProvider>();

    final token = authProvider.token;

    if (token == null) {
      _showMessage(l10n.sessionExpired);

      return;
    }

    final success = await profileProvider.createProfile(
      token: token,

      languageCode: context.read<LanguageProvider>().locale.languageCode,

      data: {
        // "not_sure" is an onboarding UI value; API accepts standard ids only.
        'skin_type': _selectedSkinType == 'not_sure'
            ? 'combination'
            : _selectedSkinType!,
        'sensitivity_level': _isSensitive! ? 'high' : 'low',
        'birth_date': _formatDate(_birthDate!),
        'cycle_length': cycleLength,
        'period_length': periodLength,
        'cycle_start_date': _formatDate(_lastCycleDate!),
      },
    );

    if (success && mounted) {
      final languageCode = context.read<LanguageProvider>().locale.languageCode;
      final firstName = context.read<AuthProvider>().displayFirstName;
      final points = context.read<PointsProvider>();
      await NotificationService.instance.scheduleBirthdayReminder(
        birthDate: _birthDate!,
        languageCode: languageCode,
        firstName: firstName,
        countryCode: authProvider.countryCode,
      );
      final uid = authProvider.userId;
      if (uid != null) {
        await points.bootstrap(token: token, userId: uid);
        await points.refreshAndAnnounceDelta(
          label: l10n.pointsLedgerLabel('profile_complete'),
          eventTypeHint: 'profile_complete',
        );
      }
    }

    if (!success && mounted) {
      _showMessage(
        profileProvider.errorMessage ?? l10n.onboardingProfileSaveFailed,
        isError: true,
      );
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (isError) {
      SeraSnackBar.showError(context, message);
    } else {
      SeraSnackBar.showInfo(context, message);
    }
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');

    final day = date.day.toString().padLeft(2, '0');

    return '${date.year}-$month-$day';
  }

  String _stepTitle(AppLocalizations l10n) {
    switch (_currentStep) {
      case 0:
        return l10n.onboardingStepSkinTitle;

      case 1:
        return l10n.onboardingStepSensitivityTitle;

      case 2:
        return l10n.onboardingStepAgeTitle;

      default:
        return l10n.onboardingStepCycleTitle;
    }
  }

  String _stepSubtitle(AppLocalizations l10n) {
    switch (_currentStep) {
      case 0:
        return l10n.onboardingStepSkinSubtitle;

      case 1:
        return l10n.onboardingStepSensitivitySubtitle;

      case 2:
        return l10n.onboardingStepAgeSubtitle;

      default:
        return l10n.onboardingStepCycleSubtitle;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    final ciloria = context.sera;

    final l10n = context.l10n;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: SeraColors.spacingMd),

            _buildHeader(theme, colorScheme, l10n),

            const SizedBox(height: SeraColors.spacingMd),

            Expanded(
              child: PageView(
                controller: _pageController,

                physics: const NeverScrollableScrollPhysics(),

                onPageChanged: (index) => setState(() => _currentStep = index),

                children: [
                  _buildSkinTypeStep(theme, colorScheme, ciloria, l10n),

                  _buildSensitivityStep(theme, colorScheme, ciloria, l10n),

                  _buildAgeStep(theme, colorScheme, ciloria, l10n),

                  _buildCycleStep(theme, colorScheme, l10n),
                ],
              ),
            ),

            _buildBottomActions(theme, colorScheme, l10n),

            const SizedBox(height: SeraColors.spacingMd),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    ThemeData theme,

    ColorScheme colorScheme,

    AppLocalizations l10n,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SeraColors.spacingLg),

      child: Column(
        children: [
          Row(
            children: List.generate(4, (index) {
              final isActive = index <= _currentStep;

              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),

                  margin: EdgeInsetsDirectional.only(end: index == 3 ? 0 : 8),

                  height: 6,

                  decoration: BoxDecoration(
                    color: isActive
                        ? SeraColors.blushPinkDeep
                        : SeraColors.blushPinkDeep.withValues(alpha: 0.25),

                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              );
            }),
          ),

          const SizedBox(height: SeraColors.spacingMd),

          Text(
            _stepTitle(l10n),

            style: theme.textTheme.headlineSmall?.copyWith(
              color: SeraColors.blushPinkDeep,
            ),

            textAlign: TextAlign.center,
          ),

          const SizedBox(height: SeraColors.spacingSm),

          Text(
            _stepSubtitle(l10n),

            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),

            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSkinTypeStep(
    ThemeData theme,

    ColorScheme colorScheme,

    SeraThemeExtension ciloria,

    AppLocalizations l10n,
  ) {
    const options = [
      _SkinTypeOption(value: 'oily', icon: Icons.water_drop_outlined),
      _SkinTypeOption(value: 'dry', icon: Icons.wb_sunny_outlined),
      _SkinTypeOption(value: 'combination', icon: Icons.blur_on),
      _SkinTypeOption(value: 'normal', icon: Icons.spa_outlined),
    ];

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: SeraColors.spacingLg),
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: options.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: SeraColors.spacingMd,
            mainAxisSpacing: SeraColors.spacingMd,
            childAspectRatio: 1.05,
          ),
          itemBuilder: (context, index) {
            final option = options[index];
            final isSelected = _selectedSkinType == option.value;
            final label = l10n.skinTypeShort(option.value);
            return InkWell(
              onTap: () => setState(() => _selectedSkinType = option.value),
              borderRadius: BorderRadius.circular(SeraColors.radiusMd),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.all(SeraColors.spacingMd),
                decoration: BoxDecoration(
                  color: isSelected ? SeraColors.lightPink : ciloria.cardFill,
                  borderRadius: BorderRadius.circular(SeraColors.radiusMd),
                  border: Border.all(
                    color: isSelected
                        ? SeraColors.primaryPink
                        : Colors.transparent,
                    width: 2,
                  ),
                  boxShadow: [
                    if (isSelected)
                      BoxShadow(
                        color: SeraColors.primaryPink.withValues(alpha: 0.15),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      option.icon,
                      size: 34,
                      color: isSelected
                          ? SeraColors.blushPinkDeep
                          : colorScheme.secondary,
                    ),
                    const SizedBox(height: SeraColors.spacingSm),
                    Text(
                      label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: isSelected
                            ? SeraColors.blushPinkDeep
                            : colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: SeraColors.spacingMd),
        OutlinedButton(
          onPressed: () => setState(() => _selectedSkinType = 'not_sure'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            foregroundColor: _selectedSkinType == 'not_sure'
                ? SeraColors.blushPinkDeep
                : SeraColors.textSecondary,
            side: BorderSide(
              color: _selectedSkinType == 'not_sure'
                  ? SeraColors.blushPinkDeep
                  : SeraColors.blushPink.withValues(alpha: 0.45),
              width: _selectedSkinType == 'not_sure' ? 2 : 1,
            ),
          ),
          child: Text(l10n.onboardingSkinTypeNotSure),
        ),
        const SizedBox(height: SeraColors.spacingSm),
        TextButton(
          onPressed: _openSkinTypeShortcut,
          style: TextButton.styleFrom(
            foregroundColor: SeraColors.blushPinkDeep,
            minimumSize: const Size(48, 48),
          ),
          child: Text(
            l10n.onboardingSkinTypeShortcut,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: SeraColors.blushPinkDeep,
              decoration: TextDecoration.underline,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openSkinTypeShortcut() async {
    // Onboarding: questionnaire only (no camera / no profile-update dialogs).
    final result = await Navigator.of(context).push<SkinTypeResult>(
      MaterialPageRoute<SkinTypeResult>(
        builder: (_) => const SkinTypeChoiceScreen(
          returnResultOnly: true,
          allowCamera: false,
        ),
      ),
    );
    if (!mounted || result == null || !result.isReliable) {
      return;
    }
    setState(() {
      _selectedSkinType = result.skinType;
      final sens = result.sensitivityLevel.trim().toLowerCase();
      if (sens == 'high' || sens == 'sensitive') {
        _isSensitive = true;
      } else if (sens == 'low' || sens == 'normal') {
        _isSensitive = false;
      }
    });
  }

  Widget _buildSensitivityStep(
    ThemeData theme,

    ColorScheme colorScheme,

    SeraThemeExtension ciloria,

    AppLocalizations l10n,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SeraColors.spacingLg),

      child: Column(
        children: [
          _buildChoiceCard(
            theme: theme,

            colorScheme: colorScheme,

            ciloria: ciloria,

            label: l10n.onboardingSensitiveYes,

            subtitle: l10n.onboardingSensitiveYesSub,

            selected: _isSensitive == true,

            onTap: () => setState(() => _isSensitive = true),
          ),

          const SizedBox(height: SeraColors.spacingMd),

          _buildChoiceCard(
            theme: theme,

            colorScheme: colorScheme,

            ciloria: ciloria,

            label: l10n.onboardingSensitiveNo,

            subtitle: l10n.onboardingSensitiveNoSub,

            selected: _isSensitive == false,

            onTap: () => setState(() => _isSensitive = false),
          ),
        ],
      ),
    );
  }

  Widget _buildChoiceCard({
    required ThemeData theme,

    required ColorScheme colorScheme,

    required SeraThemeExtension ciloria,

    required String label,

    required String subtitle,

    required bool selected,

    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,

      borderRadius: BorderRadius.circular(SeraColors.radiusMd),

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),

        width: double.infinity,

        padding: const EdgeInsets.all(SeraColors.spacingLg),

        decoration: BoxDecoration(
          color: selected ? SeraColors.lightPink : ciloria.cardFill,

          borderRadius: BorderRadius.circular(SeraColors.radiusMd),

          border: Border.all(
            color: selected ? SeraColors.primaryPink : Colors.transparent,

            width: 2,
          ),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              label,

              style: theme.textTheme.titleLarge?.copyWith(
                color: selected
                    ? SeraColors.blushPinkDeep
                    : colorScheme.onSurface,
              ),
            ),

            const SizedBox(height: 6),

            if (subtitle.isNotEmpty)
              Text(subtitle, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _buildAgeStep(
    ThemeData theme,
    ColorScheme colorScheme,
    SeraThemeExtension ciloria,
    AppLocalizations l10n,
  ) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: SeraColors.spacingLg),
      children: [
        InkWell(
          onTap: _pickBirthDate,
          borderRadius: BorderRadius.circular(SeraColors.radiusSm),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: l10n.onboardingBirthDateLabel,
              prefixIcon: const Icon(Icons.cake_outlined),
              floatingLabelBehavior: FloatingLabelBehavior.always,
              contentPadding: const EdgeInsets.fromLTRB(
                SeraColors.spacingMd,
                SeraColors.spacingMd + 4,
                SeraColors.spacingMd,
                SeraColors.spacingMd,
              ),
            ),
            child: Text(
              _birthDate == null
                  ? l10n.onboardingBirthDateHint
                  : _formatDate(_birthDate!),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: _birthDate == null
                    ? colorScheme.onSurfaceVariant
                    : colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCycleStep(
    ThemeData theme,

    ColorScheme colorScheme,

    AppLocalizations l10n,
  ) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: SeraColors.spacingLg),

      children: [
        _buildNumberField(
          label: l10n.onboardingCycleLengthLabel,

          controller: _cycleLengthController,

          onChanged: (value) =>
              _cycleLength = int.tryParse(value) ?? _cycleLength,
        ),

        const SizedBox(height: SeraColors.spacingMd),

        _buildNumberField(
          label: l10n.onboardingPeriodLengthLabel,

          controller: _periodLengthController,

          onChanged: (value) =>
              _periodLength = int.tryParse(value) ?? _periodLength,
        ),

        const SizedBox(height: SeraColors.spacingMd),

        InkWell(
          onTap: _pickLastCycleDate,

          borderRadius: BorderRadius.circular(SeraColors.radiusSm),

          child: InputDecorator(
            decoration: InputDecoration(
              labelText: l10n.onboardingLastPeriodLabel,

              prefixIcon: const Icon(Icons.calendar_month_outlined),
            ),

            child: Text(
              _lastCycleDate == null
                  ? l10n.onboardingPickDateHint
                  : _formatDate(_lastCycleDate!),

              style: theme.textTheme.bodyMedium?.copyWith(
                color: _lastCycleDate == null
                    ? colorScheme.onSurfaceVariant
                    : colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNumberField({
    required String label,

    required TextEditingController controller,

    required ValueChanged<String> onChanged,
  }) {
    return TextFormField(
      controller: controller,

      keyboardType: TextInputType.number,

      inputFormatters: [FilteringTextInputFormatter.digitsOnly],

      onChanged: onChanged,

      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        contentPadding: const EdgeInsets.fromLTRB(
          SeraColors.spacingMd,
          SeraColors.spacingMd + 4,
          SeraColors.spacingMd,
          SeraColors.spacingMd,
        ),
      ),
    );
  }

  Widget _buildBottomActions(
    ThemeData theme,

    ColorScheme colorScheme,

    AppLocalizations l10n,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SeraColors.spacingLg),

      child: Row(
        children: [
          if (_currentStep > 0)
            TextButton(
              onPressed: () => _goToStep(_currentStep - 1),

              child: Text(l10n.onboardingBack),
            ),

          const Spacer(),

          Consumer<ProfileProvider>(
            builder: (context, profileProvider, _) {
              final isLoading = profileProvider.isSubmittingProfile;

              final isLastStep = _currentStep == 3;

              return FilledButton(
                onPressed: isLoading ? null : _handleNext,

                style: FilledButton.styleFrom(
                  minimumSize: Size(isLastStep ? 180 : 120, 48),
                ),

                child: isLoading
                    ? SizedBox(
                        height: 22,

                        width: 22,

                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,

                          color: colorScheme.onPrimary,
                        ),
                      )
                    : Text(
                        isLastStep
                            ? l10n.onboardingFinish
                            : l10n.onboardingNext,
                      ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SkinTypeOption {
  const _SkinTypeOption({required this.value, required this.icon});

  final String value;

  final IconData icon;
}
