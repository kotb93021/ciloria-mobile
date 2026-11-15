import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

import 'package:provider/provider.dart';

import '../../core/services/notification_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/points_provider.dart';
import '../../providers/profile_provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/sensitivity_choice.dart';
import '../../models/skin_type_result.dart';
import '../theme.dart';
import '../widgets/sensitivity_widgets.dart';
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

  /// PROMPT 55A — none | all | specific (null until she picks).
  String? _sensitivityMode;

  /// Kept when she goes Back, but only sent when mode == specific.
  final Set<String> _sensitivityTriggers = {};

  /// Logical steps. The trigger screen only exists for "specific".
  List<_OnboardingStep> get _steps => [
        _OnboardingStep.skin,
        _OnboardingStep.sensitivity,
        if (_sensitivityMode == kSensitivityModeSpecific)
          _OnboardingStep.triggers,
        _OnboardingStep.age,
        _OnboardingStep.cycle,
      ];

  _OnboardingStep get _step => _steps[_currentStep.clamp(0, _steps.length - 1)];

  bool get _isLastStep => _currentStep >= _steps.length - 1;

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
    final step = _step;

    if (step == _OnboardingStep.skin && _selectedSkinType == null) {
      SeraSnackBar.showInfo(context, context.l10n.onboardingPickAnswer);

      return;
    }

    if (step == _OnboardingStep.sensitivity && _sensitivityMode == null) {
      SeraSnackBar.showInfo(context, context.l10n.onboardingPickAnswer);

      return;
    }

    if (step == _OnboardingStep.triggers && _sensitivityTriggers.isEmpty) {
      // The Next button is disabled in this case; guard anyway.
      return;
    }

    if (step == _OnboardingStep.age && _birthDate == null) {
      SeraSnackBar.showInfo(context, context.l10n.onboardingBirthDateRequired);

      return;
    }

    if (!_isLastStep) {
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
        // PROMPT 55A: mode + triggers + derived legacy level.
        ...sensitivityPayload(
          mode: _sensitivityMode!,
          triggers: _sensitivityTriggers,
        ),
        'birth_date': _formatDate(_birthDate!),
        'cycle_length': cycleLength,
        'period_length': periodLength,
        'cycle_start_date': _formatDate(_lastCycleDate!),
      },
    );

    if (success && mounted) {
      // She made the choice here — the one-time Home card is not for her.
      await profileProvider.markSensitivityChoiceMade(authProvider.userId);
      if (!mounted) return;
      final languageCode = context.read<LanguageProvider>().locale.languageCode;
      final firstName = context.read<AuthProvider>().displayFirstName;
      final points = context.read<PointsProvider>();
      try {
        await NotificationService.instance.scheduleBirthdayReminder(
          birthDate: _birthDate!,
          languageCode: languageCode,
          firstName: firstName,
          countryCode: authProvider.countryCode,
        );
      } catch (_) {
        // A reminder that cannot be scheduled must not block onboarding.
      }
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
    switch (_step) {
      case _OnboardingStep.skin:
        return l10n.onboardingStepSkinTitle;

      case _OnboardingStep.sensitivity:
        return l10n.onboardingStepSensitivityTitle;

      case _OnboardingStep.triggers:
        return l10n.sensitivityTriggersTitle;

      case _OnboardingStep.age:
        return l10n.onboardingStepAgeTitle;

      case _OnboardingStep.cycle:
        return l10n.onboardingStepCycleTitle;
    }
  }

  String _stepSubtitle(AppLocalizations l10n) {
    switch (_step) {
      case _OnboardingStep.skin:
        return l10n.onboardingStepSkinSubtitle;

      case _OnboardingStep.sensitivity:
        return l10n.onboardingStepSensitivitySubtitle;

      case _OnboardingStep.triggers:
        return l10n.sensitivityTriggersSubtitle;

      case _OnboardingStep.age:
        return l10n.onboardingStepAgeSubtitle;

      case _OnboardingStep.cycle:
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
                  for (final step in _steps)
                    switch (step) {
                      _OnboardingStep.skin =>
                        _buildSkinTypeStep(theme, colorScheme, ciloria, l10n),
                      _OnboardingStep.sensitivity =>
                        _buildSensitivityStep(),
                      _OnboardingStep.triggers => _buildTriggersStep(),
                      _OnboardingStep.age =>
                        _buildAgeStep(theme, colorScheme, ciloria, l10n),
                      _OnboardingStep.cycle =>
                        _buildCycleStep(theme, colorScheme, l10n),
                    },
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
            children: List.generate(_steps.length, (index) {
              final isActive = index <= _currentStep;

              return Expanded(
                child: AnimatedContainer(
                  key: Key('onboarding_progress_$index'),
                  duration: const Duration(milliseconds: 250),

                  margin: EdgeInsetsDirectional.only(
                    end: index == _steps.length - 1 ? 0 : 8,
                  ),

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
          onPressed: () async {
            setState(() => _selectedSkinType = 'not_sure');
            await _openSkinTypeShortcut();
          },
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
      ],
    );
  }

  Future<void> _openSkinTypeShortcut() async {
    // Onboarding: questionnaire only when she picks "not sure".
    final result = await Navigator.of(context).push<SkinTypeResult>(
      MaterialPageRoute<SkinTypeResult>(
        builder: (_) => const SkinTypeChoiceScreen(returnResultOnly: true),
      ),
    );
    if (!mounted || result == null || !result.isReliable) {
      return;
    }
    setState(() {
      _selectedSkinType = result.skinType;
      // PROMPT 55A: the quiz maps to all / none only (high => all).
      _sensitivityMode = sensitivityModeFromQuizLevel(result.sensitivityLevel);
    });
  }

  Widget _buildSensitivityStep() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: SeraColors.spacingLg),
      children: [
        SensitivityModeOptions(
          mode: _sensitivityMode,
          onChanged: (mode) => setState(() => _sensitivityMode = mode),
        ),
      ],
    );
  }

  /// PROMPT 55A — only reached for "specific"; same style as the other steps.
  Widget _buildTriggersStep() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: SeraColors.spacingLg),
      children: [
        SensitivityTriggerChips(
          selected: _sensitivityTriggers,
          onToggle: (code) => setState(() {
            if (!_sensitivityTriggers.remove(code)) {
              _sensitivityTriggers.add(code);
            }
          }),
        ),
      ],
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
              key: const Key('onboarding_back'),
              onPressed: () => _goToStep(_currentStep - 1),

              child: Text(l10n.onboardingBack),
            ),

          const Spacer(),

          Consumer<ProfileProvider>(
            builder: (context, profileProvider, _) {
              final isLoading = profileProvider.isSubmittingProfile;

              final isLastStep = _isLastStep;

              // PROMPT 55A: Next stays disabled until >= 1 trigger chip.
              final triggersIncomplete =
                  _step == _OnboardingStep.triggers &&
                      _sensitivityTriggers.isEmpty;

              return FilledButton(
                key: const Key('onboarding_next'),
                onPressed: (isLoading || triggersIncomplete)
                    ? null
                    : _handleNext,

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

enum _OnboardingStep { skin, sensitivity, triggers, age, cycle }

class _SkinTypeOption {
  const _SkinTypeOption({required this.value, required this.icon});

  final String value;

  final IconData icon;
}
