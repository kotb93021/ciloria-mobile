import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/chat_models.dart';
import '../../models/subscription_tier.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/routine_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../../utils/feature_gate.dart';
import '../theme.dart';
import '../widgets/feature_gate_widget.dart';
import '../widgets/ingredient_conflict_banner.dart';
import 'chat_screen.dart';

class OwnedProductsRoutineScreen extends StatefulWidget {
  const OwnedProductsRoutineScreen({super.key});

  @override
  State<OwnedProductsRoutineScreen> createState() =>
      _OwnedProductsRoutineScreenState();
}

class _OwnedProductsRoutineScreenState
    extends State<OwnedProductsRoutineScreen> {
  final _controller = TextEditingController();
  final _selectedFromArchive = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadArchive());
  }

  Future<void> _loadArchive() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) {
      return;
    }
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final history = context.read<ScanHistoryProvider>();
    if (!history.hasLoaded) {
      await history.loadHistory(token: token, languageCode: languageCode);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<String> _collectProducts() {
    final manual = _controller.text
        .split(RegExp(r'[\n,;]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty);
    return {...manual, ..._selectedFromArchive}.toList();
  }

  Future<void> _buildRoutine() async {
    final products = _collectProducts();
    final l10n = context.l10n;
    if (products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.ownedProductsEmptyError)),
      );
      return;
    }

    // Server-enforced paid gate — also block early in the UI so free
    // accounts see the upgrade sheet instead of a raw API error.
    final allowed = await ensureStandardAccess(context);
    if (!allowed || !mounted) {
      return;
    }

    final token = context.read<AuthProvider>().token;
    final userId = context.read<AuthProvider>().userId;
    if (token == null) {
      return;
    }

    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final routineProvider = context.read<RoutineProvider>();
    final profile = context.read<ProfileProvider>().profile;

    await routineProvider.generateFromOwnedProducts(
      token: token,
      products: products,
      languageCode: languageCode,
      userId: userId,
      profile: profile,
    );

    if (!mounted) {
      return;
    }

    if (routineProvider.errorMessage != null) {
      final message = routineProvider.errorMessage!;
      // Surface upgrade sheet when the sticky provider error is a lock/limit.
      if (message == l10n.featureLockedUpgradeRequired ||
          message == l10n.featureLimitReached) {
        await FeatureGateWidget.showUpgradeSheet(
          context,
          requiredTier: SubscriptionTier.standard,
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      return;
    }

    final conflicts = routineProvider.routine?.ingredientConflicts ?? const [];
    if (conflicts.isNotEmpty) {
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(l10n.conflictCheckerTitle),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: IngredientConflictBannerList(conflicts: conflicts),
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.dialogOk),
              ),
            ],
          );
        },
      );
    }

    if (!mounted) {
      return;
    }

    final missing =
        routineProvider.routine?.missingEssentialSteps ?? const [];

    if (missing.isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(l10n.ownedProductsMissingTitle),
            content: Text(l10n.ownedProductsMissingBody),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.dialogOk),
              ),
            ],
          );
        },
      );
    }

    if (!mounted) {
      return;
    }

    // Soft chat entry after a successful owned-products routine.
    final askChat = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.ownedProductsTitle),
          content: Text(l10n.chatAskAboutRoutine),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.dialogOk),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.chatAskAboutRoutine),
            ),
          ],
        );
      },
    );

    if (!mounted) {
      return;
    }

    // Always return to Home so the new routine result is visible.
    Navigator.of(context).pop();

    if (askChat == true && mounted) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => const ChatScreen(source: ChatSource.ownedRoutine),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final history = context.watch<ScanHistoryProvider>();
    final routineProvider = context.watch<RoutineProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.ownedProductsTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.ownedProductsSubtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: SeraColors.spacingMd),
            TextField(
              controller: _controller,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: l10n.ownedProductsHint,
                filled: true,
                fillColor: SeraColors.inputFill,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(SeraColors.radiusSm),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: SeraColors.spacingLg),
            Text(
              l10n.ownedProductsFromArchive,
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: SeraColors.spacingSm),
            if (history.isLoading && history.items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(SeraColors.spacingMd),
                child: Center(
                  child: CircularProgressIndicator(
                    color: SeraColors.blushPinkDeep,
                  ),
                ),
              )
            else if (history.items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 28,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.ownedProductsNoArchive,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: history.items.map((item) {
                  final selected = _selectedFromArchive.contains(item.productLabel);
                  return FilterChip(
                    label: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: Text(
                        item.productLabel,
                        softWrap: true,
                        maxLines: 2,
                        overflow: TextOverflow.visible,
                      ),
                    ),
                    selected: selected,
                    onSelected: (value) {
                      setState(() {
                        if (value) {
                          _selectedFromArchive.add(item.productLabel);
                        } else {
                          _selectedFromArchive.remove(item.productLabel);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            const SizedBox(height: SeraColors.spacingLg),
            FilledButton.icon(
              onPressed: routineProvider.isLoading ? null : _buildRoutine,
              icon: routineProvider.isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: SeraColors.onPrimary,
                      ),
                    )
                  : const Icon(Icons.science_outlined),
              label: Text(l10n.ownedProductsBuildButton),
            ),
          ],
        ),
      ),
    );
  }
}
