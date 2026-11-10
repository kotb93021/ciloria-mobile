import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../utils/app_languages.dart';
import '../../utils/locale_refresh.dart';
import '../theme.dart';

export '../../utils/app_languages.dart' show showComingSoonLanguages;

/// Shared language rows for first-launch and settings.
class LanguageList extends StatelessWidget {
  const LanguageList({
    super.key,
    required this.selectedCode,
    required this.onSelectAvailable,
    this.onTapUnavailable,
    this.showComingSoon = showComingSoonLanguages,
    this.shrinkWrap = false,
    this.physics,
  });

  final String selectedCode;
  final ValueChanged<AppLanguage> onSelectAvailable;
  final ValueChanged<AppLanguage>? onTapUnavailable;
  final bool showComingSoon;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = showComingSoon
        ? kAppLanguages
        : kAppLanguages.where((l) => l.isAvailable).toList();

    return ListView.separated(
      shrinkWrap: shrinkWrap,
      physics: physics,
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final lang = items[index];
        final selected = lang.isAvailable && lang.code == selectedCode;
        final enabled = lang.isAvailable;

        return Semantics(
          button: true,
          enabled: enabled,
          selected: selected,
          label: '${lang.nativeName}, ${lang.englishName}'
              '${enabled ? '' : ', ${l10n.languageComingSoon}'}',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(SeraColors.radiusMd),
              onTap: () {
                if (enabled) {
                  onSelectAvailable(lang);
                } else {
                  onTapUnavailable?.call(lang);
                }
              },
              child: Ink(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? SeraColors.vipGoldSoft
                      : SeraColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(SeraColors.radiusMd),
                  border: Border.all(
                    color: selected
                        ? SeraColors.ciloriaGold.withValues(alpha: 0.65)
                        : SeraColors.blushPinkDeep.withValues(alpha: 0.18),
                    width: selected ? 1.6 : 1,
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Opacity(
                    opacity: enabled ? 1 : 0.55,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lang.nativeName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: SeraColors.textBody,
                                    ),
                              ),
                              Text(
                                enabled
                                    ? lang.englishName
                                    : '${lang.englishName} · ${l10n.languageComingSoon}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: SeraColors.textSecondary,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        if (selected)
                          const Icon(
                            Icons.check_circle_rounded,
                            color: SeraColors.ciloriaGold,
                            size: 26,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

void showLanguageComingSoonMessage(BuildContext context) {
  final l10n = context.l10n;
  ScaffoldMessenger.of(context).clearSnackBars();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(l10n.languageComingSoonMessage)),
  );
}

/// Bottom sheet using the same [LanguageList] (settings / login).
///
/// When [availableOnly] is true (Profile), coming-soon languages are omitted.
Future<void> showLanguagePickerSheet(
  BuildContext context, {
  bool availableOnly = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: SeraColors.creamDark,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(SeraColors.radiusLg),
      ),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Consumer<LanguageProvider>(
            builder: (context, language, _) {
              final l10n = context.l10n;
              final height = availableOnly
                  ? MediaQuery.sizeOf(context).height * 0.36
                  : MediaQuery.sizeOf(context).height * 0.62;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: SeraColors.blushPink.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.languageLabel,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: SeraColors.blushPinkDeep,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: height,
                    child: LanguageList(
                      selectedCode: language.locale.languageCode,
                      showComingSoon: !availableOnly && showComingSoonLanguages,
                      onSelectAvailable: (lang) async {
                        await language.setAppLanguage(lang);
                        if (!context.mounted) {
                          return;
                        }
                        await refreshContentForLocale(context, lang.code);
                        if (context.mounted) {
                          Navigator.of(context).maybePop();
                        }
                      },
                      onTapUnavailable: availableOnly
                          ? null
                          : (_) => showLanguageComingSoonMessage(context),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );
    },
  );
}
