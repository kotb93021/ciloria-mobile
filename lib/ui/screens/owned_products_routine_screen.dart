import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/api_service.dart';
import '../../l10n/app_localizations.dart';
import '../../models/subscription_tier.dart';
import '../../providers/auth_provider.dart';
import '../../providers/irritation_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/routine_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../../utils/clinic_maps_launcher.dart';
import '../../utils/feature_gate.dart';
import '../../utils/routine_builder_candidates.dart';
import '../../utils/routine_builder_catalog.dart';
import '../theme.dart';
import '../widgets/feature_gate_widget.dart';
import '../widgets/irritated_now_sheet.dart';
import 'face_scan_screen.dart';
import 'owned_products_routine_result_screen.dart';
import 'scan_screen.dart';

/// Routine-from-products builder (PROMPT 42B / 54): goals (max 3), her
/// passed-check products per category, free build, calm-steps + clinic.
class OwnedProductsRoutineScreen extends StatefulWidget {
  const OwnedProductsRoutineScreen({
    super.key,
    this.prefillGoals = const [],
    this.apiService,
  });

  /// Goal ids or concern codes to pre-select (e.g. from a care course).
  final List<String> prefillGoals;

  /// Test seam.
  final ApiService? apiService;

  @override
  State<OwnedProductsRoutineScreen> createState() =>
      _OwnedProductsRoutineScreenState();
}

class _OwnedProductsRoutineScreenState
    extends State<OwnedProductsRoutineScreen> {
  final List<String> _selectedGoals = [];
  final Set<int> _selectedScanIds = {};
  final Map<int, String> _assignedCategory = {};
  RoutineBuilderSnapshot? _snapshot;
  bool _loadingSnapshot = true;
  List<String> _faceConcerns = const [];

  ApiService get _api => widget.apiService ?? ApiService();

  @override
  void initState() {
    super.initState();
    _selectedGoals.addAll(goalIdsFromPrefill(widget.prefillGoals));
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) {
      setState(() => _loadingSnapshot = false);
      return;
    }
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final history = context.read<ScanHistoryProvider>();
    if (!history.hasLoaded) {
      await history.loadHistory(token: token, languageCode: languageCode);
    }
    try {
      final rows = await _api.fetchFaceScanHistory(
        token: token,
        languageCode: languageCode,
      );
      if (rows.isNotEmpty) {
        final concerns = rows.first['concerns'];
        if (concerns is List) {
          _faceConcerns = concerns.map((e) => e.toString()).toList();
        }
      }
    } catch (_) {
      _faceConcerns = const [];
    }
    final snap = await loadRoutineBuilderSnapshot(
      api: _api,
      token: token,
      history: history.items,
      faceConcerns: _faceConcerns,
      languageCode: languageCode,
    );
    if (!mounted) return;
    setState(() {
      _snapshot = snap;
      _loadingSnapshot = false;
      _selectedGoals.retainWhere(snap.goalIds.contains);
      if (_selectedGoals.isEmpty && snap.goalsFromFaceScan) {
        _selectedGoals.addAll(snap.goalIds.take(kRoutineBuilderMaxGoals));
      }
    });
  }

  void _toggleGoal(String id) {
    if (_selectedGoals.contains(id)) {
      setState(() => _selectedGoals.remove(id));
      return;
    }
    if (_selectedGoals.length >= kRoutineBuilderMaxGoals) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          key: const Key('owned_products_goals_limit'),
          content: Text(context.l10n.ownedProductsGoalsLimitReached),
        ),
      );
      return;
    }
    setState(() => _selectedGoals.add(id));
  }

  void _toggleProduct(int scanId) {
    setState(() {
      if (!_selectedScanIds.remove(scanId)) {
        _selectedScanIds.add(scanId);
      }
    });
  }

  /// Selected products in display order: (scanId, label).
  List<RoutineBuilderProduct> _selectedProducts() {
    final snap = _snapshot;
    if (snap == null) return const [];
    final out = <RoutineBuilderProduct>[];
    void consider(RoutineBuilderProduct p) {
      if (!_selectedScanIds.contains(p.scanId)) return;
      if (p.label.trim().isEmpty) return;
      out.add(p);
    }

    for (final key in kRoutineBuilderCategoryKeys) {
      for (final p in snap.byCategory[key] ?? const <RoutineBuilderProduct>[]) {
        consider(p);
      }
    }
    for (final p in snap.unknown) {
      final cat = _assignedCategory[p.scanId];
      if (cat == null || cat == 'unknown') continue;
      consider(p);
    }
    return out;
  }

  List<String> _personalizationSources(AppLocalizations l10n) {
    final sources = <String>[l10n.ownedProductsSourceScanHistory];
    if (_snapshot?.goalsFromFaceScan == true || _faceConcerns.isNotEmpty) {
      sources.add(l10n.ownedProductsSourceFaceScan);
    }
    final profile = context.read<ProfileProvider>().profile;
    if ((profile?['skin_type'] ?? '').toString().trim().isNotEmpty) {
      sources.add(l10n.ownedProductsSourceSkinType);
    }
    if ((profile?['cycle_start_date'] ?? '').toString().trim().isNotEmpty ||
        (profile?['current_phase'] ?? '').toString().trim().isNotEmpty) {
      sources.add(l10n.ownedProductsSourceCycle);
    }
    return sources;
  }

  Future<void> _buildRoutine() async {
    final selected = _selectedProducts();
    if (selected.isEmpty) return;
    final l10n = context.l10n;

    final allowed = await ensureStandardAccess(context);
    if (!allowed || !mounted) return;

    final token = context.read<AuthProvider>().token;
    final userId = context.read<AuthProvider>().userId;
    if (token == null) return;

    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final routineProvider = context.read<RoutineProvider>();
    final profile = context.read<ProfileProvider>().profile;
    final sources = _personalizationSources(l10n);

    await routineProvider.generateFromOwnedProducts(
      token: token,
      products: [for (final p in selected) p.label.trim()],
      productIds: [for (final p in selected) p.scanId],
      goals: List<String>.from(_selectedGoals),
      languageCode: languageCode,
      userId: userId,
      profile: profile,
      forceRefresh: true,
    );

    if (!mounted) return;

    if (routineProvider.errorMessage != null) {
      final message = routineProvider.errorMessage!;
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

    final routine = routineProvider.routine;
    if (routine == null || !mounted) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => OwnedProductsRoutineResultScreen(
          routine: routine,
          personalizationSources: sources,
        ),
      ),
    );
  }

  Future<void> _onIrritatedNow() async {
    await context.read<IrritationProvider>().recordManualIrritation();
    if (!mounted) return;
    await showIrritatedNowGuidanceSheet(context);
  }

  Future<void> _openClinic() async {
    final l10n = context.l10n;
    final ok = await openDermatologyClinicMaps(l10n: l10n);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.routineSafetyClinicOpenFailed)),
      );
    }
  }

  void _openScan() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ScanScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final routineProvider = context.watch<RoutineProvider>();
    final snap = _snapshot;
    final hasSelection = _selectedProducts().isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.ownedProductsTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(SeraColors.spacingMd),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.ownedProductsIntro,
                key: const Key('owned_products_intro'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: SeraColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: SeraColors.spacingLg),
              Text(
                l10n.ownedProductsStep1Goals,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (_loadingSnapshot)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                Text(
                  snap?.goalsFromFaceScan == true
                      ? l10n.ownedProductsGoalsFromFaceScan
                      : l10n.ownedProductsGoalsGeneral,
                  key: const Key('owned_products_goals_source'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: SeraColors.sageGreenDeep,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (snap?.goalsFromFaceScan != true) ...[
                  const SizedBox(height: 6),
                  Text(
                    l10n.ownedProductsGoalsFaceScanHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: SeraColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    key: const Key('owned_products_face_scan_cta'),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const FaceScanScreen(),
                        ),
                      );
                    },
                    child: Text(l10n.ownedProductsGoalsFaceScanCta),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  l10n.ownedProductsGoalsMaxHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: SeraColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final id
                        in snap?.goalIds ?? kRoutineBuilderGeneralGoalIds)
                      FilterChip(
                        key: Key('owned_goal_$id'),
                        label: Text(l10n.ownedProductsGoalLabel(id)),
                        selected: _selectedGoals.contains(id),
                        onSelected: (_) => _toggleGoal(id),
                      ),
                  ],
                ),
                const SizedBox(height: SeraColors.spacingLg),
                Text(
                  l10n.ownedProductsStep2Products,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                if (snap != null && snap.excludedCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      l10n.ownedProductsNotIncludedNote(snap.excludedCount),
                      key: const Key('owned_products_not_included'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: SeraColors.textSecondary,
                      ),
                    ),
                  ),
                for (final key in kRoutineBuilderCategoryKeys)
                  _CategorySection(
                    categoryKey: key,
                    title: l10n.ownedProductsCategoryTitle(key),
                    products: snap?.byCategory[key] ?? const [],
                    lookFor: snap?.lookForByCategory[key] ??
                        l10n.ownedProductsLookForHint(key),
                    selectedIds: _selectedScanIds,
                    onToggle: _toggleProduct,
                    onScan: _openScan,
                    addLabel: l10n.ownedProductsAddToggle,
                    scanLabel: l10n.ownedProductsScanProductCta,
                  ),
                if (snap != null && snap.unknown.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    l10n.ownedProductsCategoryTitle('unknown'),
                    key: const Key('owned_products_unknown_section'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final p in snap.unknown)
                    _UnknownProductRow(
                      product: p,
                      assigned: _assignedCategory[p.scanId],
                      selected: _selectedScanIds.contains(p.scanId),
                      assignLabel: l10n.ownedProductsAssignCategory,
                      addLabel: l10n.ownedProductsAddToggle,
                      categoryTitle: l10n.ownedProductsCategoryTitle,
                      onAssign: (cat) {
                        setState(() {
                          _assignedCategory[p.scanId] = cat;
                          if (cat != 'unknown') {
                            _selectedScanIds.add(p.scanId);
                          }
                        });
                      },
                      onToggle: () => _toggleProduct(p.scanId),
                    ),
                ],
                const SizedBox(height: SeraColors.spacingLg),
                Text(
                  l10n.ownedProductsStep3Build,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const Key('owned_products_build'),
                  onPressed: routineProvider.isLoading || !hasSelection
                      ? null
                      : _buildRoutine,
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
                if (!hasSelection) ...[
                  const SizedBox(height: 6),
                  Text(
                    l10n.ownedProductsSelectAtLeastOne,
                    key: const Key('owned_products_select_hint'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: SeraColors.textSecondary,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: SeraColors.spacingLg),
              FilledButton(
                key: const Key('owned_products_irritated_now'),
                onPressed: _onIrritatedNow,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(l10n.routineSafetyIrritatedNowCta),
              ),
              const SizedBox(height: SeraColors.spacingSm),
              OutlinedButton.icon(
                key: const Key('owned_products_find_clinic'),
                onPressed: _openClinic,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: const Icon(Icons.local_hospital_outlined),
                label: Text(l10n.routineSafetyFindClinicCta),
              ),
              const SizedBox(height: SeraColors.spacingLg),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.categoryKey,
    required this.title,
    required this.products,
    required this.lookFor,
    required this.selectedIds,
    required this.onToggle,
    required this.onScan,
    required this.addLabel,
    required this.scanLabel,
  });

  final String categoryKey;
  final String title;
  final List<RoutineBuilderProduct> products;
  final String lookFor;
  final Set<int> selectedIds;
  final ValueChanged<int> onToggle;
  final VoidCallback onScan;
  final String addLabel;
  final String scanLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            key: Key('owned_cat_title_$categoryKey'),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: SeraColors.sageGreenDeep,
            ),
          ),
          const SizedBox(height: 6),
          if (products.isEmpty) ...[
            Text(
              lookFor,
              key: Key('owned_cat_lookfor_$categoryKey'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: SeraColors.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 6),
            OutlinedButton(
              key: Key('owned_cat_scan_$categoryKey'),
              onPressed: onScan,
              child: Text(scanLabel),
            ),
          ] else
            ...products.map(
              (p) => SwitchListTile.adaptive(
                key: Key('owned_product_${p.scanId}'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  p.label,
                  softWrap: true,
                  maxLines: 2,
                ),
                subtitle: Text(addLabel),
                value: selectedIds.contains(p.scanId),
                onChanged: (_) => onToggle(p.scanId),
              ),
            ),
        ],
      ),
    );
  }
}

class _UnknownProductRow extends StatelessWidget {
  const _UnknownProductRow({
    required this.product,
    required this.assigned,
    required this.selected,
    required this.assignLabel,
    required this.addLabel,
    required this.categoryTitle,
    required this.onAssign,
    required this.onToggle,
  });

  final RoutineBuilderProduct product;
  final String? assigned;
  final bool selected;
  final String assignLabel;
  final String addLabel;
  final String Function(String) categoryTitle;
  final ValueChanged<String> onAssign;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Card(
      key: Key('owned_unknown_${product.scanId}'),
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(product.label, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              isExpanded: true,
              value: assigned,
              decoration: InputDecoration(
                labelText: assignLabel,
                isDense: true,
              ),
              items: [
                for (final k in kRoutineBuilderCategoryKeys)
                  DropdownMenuItem(
                    value: k,
                    child: Text(
                      categoryTitle(k),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) {
                if (v != null) onAssign(v);
              },
            ),
            if (assigned != null && assigned != 'unknown')
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(addLabel),
                value: selected,
                onChanged: (_) => onToggle(),
              ),
          ],
        ),
      ),
    );
  }
}
