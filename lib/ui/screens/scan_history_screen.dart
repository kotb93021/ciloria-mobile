import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/scan_history_item.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../theme.dart';
import 'scan_history_detail_screen.dart';

class ScanHistoryScreen extends StatefulWidget {
  const ScanHistoryScreen({super.key});

  @override
  State<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends State<ScanHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) {
      return;
    }
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    await context.read<ScanHistoryProvider>().loadHistory(
      token: token,
      languageCode: languageCode,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final ciloria = context.sera;
    final provider = context.watch<ScanHistoryProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.scanHistoryTitle)),
      body: RefreshIndicator(
        onRefresh: _load,
        child: provider.isLoading && !provider.hasLoaded
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.35,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(
                            color: SeraColors.blushPinkDeep,
                          ),
                          const SizedBox(height: SeraColors.spacingMd),
                          Text(
                            l10n.loadingDefault,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : provider.errorMessage != null
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(SeraColors.spacingLg),
                children: [
                  Text(
                    l10n.localizeServerMessage(provider.errorMessage!),
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: SeraColors.spacingMd),
                  FilledButton(onPressed: _load, child: Text(l10n.homeRetry)),
                ],
              )
            : provider.items.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(SeraColors.spacingLg),
                children: [
                  const SizedBox(height: 48),
                  Center(
                    child: Icon(
                      Icons.history_rounded,
                      size: 64,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: SeraColors.spacingMd),
                  Text(
                    l10n.scanHistoryEmpty,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              )
            : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  SeraColors.spacingMd,
                  SeraColors.spacingSm,
                  SeraColors.spacingMd,
                  SeraColors.spacingLg,
                ),
                itemCount: provider.items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: SeraColors.spacingSm + 2),
                itemBuilder: (context, index) {
                  final item = provider.items[index];
                  return _ScanHistoryCard(
                    item: item,
                    dateLabel: _formatDate(item.scanDate),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ScanHistoryDetailScreen(item: item),
                        ),
                      );
                    },
                    onRename: () => _renameItem(item),
                    sera: ciloria,
                  );
                },
              ),
      ),
    );
  }

  Future<void> _renameItem(ScanHistoryItem item) async {
    final l10n = context.l10n;
    final controller = TextEditingController(text: item.titleFor(l10n));
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(l10n.scanRenameTitle),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(hintText: l10n.scanRenameHint),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: Text(l10n.scanRenameSave),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (name == null || name.isEmpty || !mounted) return;
    final token = context.read<AuthProvider>().token;
    if (token == null) return;
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final updated = await context.read<ScanHistoryProvider>().renameItem(
          token: token,
          scanId: item.scanId,
          displayName: name,
          languageCode: languageCode,
        );
    if (!mounted) return;
    if (updated == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.scanRenameFailed)),
      );
    }
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final y = local.year;
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$min';
  }
}

class _ScanHistoryCard extends StatelessWidget {
  const _ScanHistoryCard({
    required this.item,
    required this.dateLabel,
    required this.onTap,
    required this.onRename,
    required this.sera,
  });

  final ScanHistoryItem item;
  final String dateLabel;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final SeraThemeExtension sera;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.l10n;
    final isSafe = item.isSafe;

    return Material(
      color: colorScheme.surface,
      borderRadius: BorderRadius.circular(SeraColors.radiusMd),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(SeraColors.spacingMd),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: isSafe ? sera.safeGreenBg : sera.warningRedBg,
                  borderRadius: BorderRadius.circular(SeraColors.radiusSm),
                ),
                child: Icon(
                  Icons.science_outlined,
                  color: isSafe ? sera.safeGreen : sera.warningRedText,
                ),
              ),
              const SizedBox(width: SeraColors.spacingSm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.titleFor(l10n),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colorScheme.primary,
                      ),
                      softWrap: true,
                      maxLines: 3,
                      overflow: TextOverflow.visible,
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: SeraColors.sageGreenLight.withValues(alpha: 0.55),
                        borderRadius:
                            BorderRadius.circular(SeraColors.radiusSm),
                      ),
                      child: Text(
                        l10n.scanCategoryChipLabel(item.resolvedCategory()),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: SeraColors.sageGreenDeep,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.scanSafetyScore(item.safetyScore),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                key: Key('scan_history_rename_${item.scanId}'),
                tooltip: l10n.scanRenameTitle,
                onPressed: onRename,
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
              const SizedBox(width: 4),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSafe ? sera.safeGreen : sera.warningRed,
                  boxShadow: [
                    BoxShadow(
                      color: (isSafe ? sera.safeGreen : sera.warningRed)
                          .withValues(alpha: 0.35),
                      blurRadius: 4,
                    ),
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
