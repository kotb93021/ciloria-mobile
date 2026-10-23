import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/skin_type_result.dart';
import '../../utils/skin_type_quiz.dart';
import '../theme.dart';
import 'skin_type_result_screen.dart';

class SkinTypeQuizScreen extends StatefulWidget {
  const SkinTypeQuizScreen({
    super.key,
    this.returnResultOnly = false,
  });

  /// When true (onboarding), pop with [SkinTypeResult] instead of opening
  /// the profile-update result screen.
  final bool returnResultOnly;

  @override
  State<SkinTypeQuizScreen> createState() => _SkinTypeQuizScreenState();
}

class _SkinTypeQuizScreenState extends State<SkinTypeQuizScreen> {
  int _index = 0;
  final Map<String, String> _answers = {};

  SkinTypeQuizQuestion get _question => skinTypeQuizQuestions[_index];

  bool get _canContinue => _answers[_question.id] != null;

  void _select(String optionId) {
    setState(() => _answers[_question.id] = optionId);
  }

  void _next() {
    if (!_canContinue) {
      return;
    }
    if (_index < skinTypeQuizQuestions.length - 1) {
      setState(() => _index += 1);
      return;
    }
    final SkinTypeResult result = scoreSkinTypeQuiz(_answers);
    if (widget.returnResultOnly) {
      Navigator.of(context).pop(result);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SkinTypeResultScreen(result: result),
      ),
    );
  }

  void _back() {
    if (_index == 0) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => _index -= 1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isArabic = l10n.isArabic;
    final progress = (_index + 1) / skinTypeQuizQuestions.length;
    final selected = _answers[_question.id];

    return Scaffold(
      backgroundColor: SeraColors.offWhite,
      appBar: AppBar(
        title: Text(l10n.skinTypeQuizTitle),
        backgroundColor: SeraColors.offWhite,
        foregroundColor: SeraColors.blushPinkDeep,
        elevation: 0,
        leading: IconButton(
          tooltip: l10n.semanticsBack,
          icon: Icon(
            Icons.arrow_back,
            semanticLabel: l10n.semanticsBack,
          ),
          onPressed: _back,
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SeraColors.spacingLg,
            SeraColors.spacingSm,
            SeraColors.spacingLg,
            SeraColors.spacingLg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.skinTypeQuizProgress(
                  _index + 1,
                  skinTypeQuizQuestions.length,
                ),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: SeraColors.sageGreenDeep,
                ),
              ),
              const SizedBox(height: SeraColors.spacingSm),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: SeraColors.blushPink.withValues(alpha: 0.2),
                  color: SeraColors.blushPinkDeep,
                ),
              ),
              const SizedBox(height: SeraColors.spacingLg),
              Text(
                _question.prompt(isArabic),
                style: theme.textTheme.titleLarge?.copyWith(
                  color: SeraColors.sageGreenDeep,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: SeraColors.spacingMd),
              Expanded(
                child: ListView.separated(
                  itemCount: _question.options.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: SeraColors.spacingSm),
                  itemBuilder: (context, i) {
                    final option = _question.options[i];
                    final isSelected = selected == option.id;
                    return Material(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.circular(SeraColors.radiusMd),
                      child: InkWell(
                        onTap: () => _select(option.id),
                        borderRadius:
                            BorderRadius.circular(SeraColors.radiusMd),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SeraColors.spacingMd,
                            vertical: SeraColors.spacingMd,
                          ),
                          decoration: BoxDecoration(
                            borderRadius:
                                BorderRadius.circular(SeraColors.radiusMd),
                            border: Border.all(
                              color: isSelected
                                  ? SeraColors.blushPinkDeep
                                  : SeraColors.blushPink
                                      .withValues(alpha: 0.3),
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSelected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                color: isSelected
                                    ? SeraColors.blushPinkDeep
                                    : SeraColors.textSecondary,
                              ),
                              const SizedBox(width: SeraColors.spacingSm),
                              Expanded(
                                child: Text(
                                  option.label(isArabic),
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: SeraColors.textBody,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              FilledButton(
                onPressed: _canContinue ? _next : null,
                style: FilledButton.styleFrom(
                  backgroundColor: SeraColors.blushPinkDeep,
                  foregroundColor: SeraColors.onPrimary,
                  minimumSize: const Size.fromHeight(52),
                  disabledBackgroundColor:
                      SeraColors.blushPink.withValues(alpha: 0.35),
                ),
                child: Text(
                  _index == skinTypeQuizQuestions.length - 1
                      ? l10n.skinTypeQuizSeeResult
                      : l10n.skinTypeQuizNext,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
