import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/api_service.dart';
import '../../l10n/app_localizations.dart';
import '../../models/subscription_tier.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/profile_provider.dart';
import '../../utils/subscription_pricing.dart';
import '../theme.dart';
import '../widgets/celebration_overlay.dart';
import 'paymob_checkout_screen.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen>
    with SingleTickerProviderStateMixin {
  final _promoController = TextEditingController();
  late final AnimationController _entrance;

  SubscriptionTier _selected = SubscriptionTier.vip;
  bool _yearly = false;
  bool _activatingPromo = false;
  bool _startingCheckout = false;
  bool _showActivatedCard = false;
  String? _promoError;
  SubscriptionPricing? _pricing;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final userId = context.read<AuthProvider>().userId;
      context.read<ProfileProvider>().loadSubscription(userId);
      final pricing = await SubscriptionPricing.resolve();
      if (mounted) {
        setState(() => _pricing = pricing);
      }
    });
  }

  @override
  void dispose() {
    _promoController.dispose();
    _entrance.dispose();
    super.dispose();
  }

  Future<void> _startPaymobCheckout() async {
    final l10n = context.l10n;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    final userId = int.tryParse(auth.userId ?? '');
    if (token == null || userId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.sessionExpired)));
      return;
    }

    setState(() => _startingCheckout = true);
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    final planType = _selected == SubscriptionTier.vip ? 'vip' : 'standard';

    try {
      final checkout = await ApiService().createPaymobCheckout(
        token: token,
        userId: userId,
        planType: planType,
        billingPeriod: _yearly ? 'yearly' : 'monthly',
        languageCode: languageCode,
      );
      final iframeUrl = checkout['iframe_url']?.toString() ?? '';
      if (iframeUrl.isEmpty) {
        throw ApiException(l10n.subscriptionCheckoutError);
      }
      if (!mounted) {
        return;
      }

      final result = await Navigator.of(context).push<PaymobCheckoutResult>(
        MaterialPageRoute(
          builder: (_) => PaymobCheckoutScreen(iframeUrl: iframeUrl),
        ),
      );

      if (!mounted) {
        return;
      }

      if (result == PaymobCheckoutResult.success) {
        await context.read<ProfileProvider>().syncSubscriptionFromServer(
          token: token,
          languageCode: languageCode,
        );
        setState(() => _showActivatedCard = true);
      } else if (result == PaymobCheckoutResult.failed) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.subscriptionPaymentFailed)));
      }
    } on ApiException catch (error) {
      if (mounted) {
        final raw = error.message.toLowerCase();
        final message =
            (error.statusCode == 404 ||
                error.statusCode == 502 ||
                raw.contains('paymob') ||
                raw.contains('not found') ||
                raw.contains('not configured'))
            ? l10n.subscriptionPaymentsComingSoon
            : l10n.localizeServerMessage(
                error.message,
                statusCode: error.statusCode,
              );
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.subscriptionCheckoutError)));
      }
    } finally {
      if (mounted) {
        setState(() => _startingCheckout = false);
      }
    }
  }

  Future<void> _activatePromo() async {
    final l10n = context.l10n;
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) {
      setState(() => _promoError = l10n.sessionExpired);
      return;
    }

    setState(() {
      _activatingPromo = true;
      _promoError = null;
    });

    final profile = context.read<ProfileProvider>();
    final languageCode = context.read<LanguageProvider>().locale.languageCode;
    await profile.loadSubscription(auth.userId);

    final ok = await profile.activateBetaPromoCode(
      _promoController.text,
      token: token,
      languageCode: languageCode,
    );
    if (!mounted) {
      return;
    }

    setState(() => _activatingPromo = false);

    if (!ok) {
      setState(() => _promoError = l10n.subscriptionPromoInvalid);
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Stack(
          alignment: Alignment.center,
          children: [
            AlertDialog(
              backgroundColor: SeraColors.surfaceWhite,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(SeraColors.radiusLg),
              ),
              title: Text(
                l10n.subscriptionConfettiTitle,
                textAlign: TextAlign.center,
                softWrap: true,
                maxLines: 2,
              ),
              content: Text(
                l10n.subscriptionConfettiBody,
                textAlign: TextAlign.center,
              ),
              actionsAlignment: MainAxisAlignment.center,
              actions: [
                FilledButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    Navigator.of(context).pop(true);
                  },
                  child: Text(l10n.subscriptionConfettiCta),
                ),
              ],
            ),
            CelebrationOverlay.subscription(),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final profile = context.watch<ProfileProvider>();
    final fade = CurvedAnimation(parent: _entrance, curve: Curves.easeOutCubic);
    final slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(fade);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              SeraColors.lightPink,
              SeraColors.cream,
              SeraColors.sageGreenLight,
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: -60,
                right: -40,
                child: _GlowOrb(
                  color: SeraColors.blushPink.withValues(alpha: 0.35),
                  size: 180,
                ),
              ),
              Positioned(
                bottom: 80,
                left: -50,
                child: _GlowOrb(
                  color: SeraColors.sageGreen.withValues(alpha: 0.28),
                  size: 160,
                ),
              ),
              FadeTransition(
                opacity: fade,
                child: SlideTransition(
                  position: slide,
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverAppBar(
                        backgroundColor: Colors.transparent,
                        foregroundColor: SeraColors.textPrimary,
                        elevation: 0,
                        pinned: true,
                        title: Text(l10n.subscriptionTitle),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          SeraColors.spacingMd,
                          0,
                          SeraColors.spacingMd,
                          SeraColors.spacingXl,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            Text(
                              l10n.subscriptionHeadline,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: SeraColors.darkSage,
                                fontWeight: FontWeight.w700,
                                height: 1.25,
                              ),
                              softWrap: true,
                              maxLines: 2,
                            ),
                            const SizedBox(height: SeraColors.spacingSm),
                            Text(
                              l10n.subscriptionSubtitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: SeraColors.textSecondary,
                                height: 1.45,
                              ),
                            ),
                            if (!profile.hasActivePaidSubscription) ...[
                              const SizedBox(height: SeraColors.spacingSm),
                              Text(
                                l10n.subscriptionFreeQuota(
                                  profile.freeScansRemaining,
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: SeraColors.sageGreenDeep,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (_showActivatedCard ||
                                profile.hasActivePaidSubscription) ...[
                              const SizedBox(height: SeraColors.spacingMd),
                              _ActivatedSubscriptionCard(
                                message: l10n.subscriptionActivatedCard,
                              ),
                            ],
                            const SizedBox(height: SeraColors.spacingMd),
                            _BillingToggle(
                              yearly: _yearly,
                              onChanged: (value) =>
                                  setState(() => _yearly = value),
                              monthlyLabel: l10n.subscriptionBillingMonthly,
                              yearlyLabel: l10n.subscriptionBillingYearly,
                            ),
                            const SizedBox(height: SeraColors.spacingMd),
                            if (_pricing == null)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 24),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else ...[
                              _PlanCard(
                                selected:
                                    _selected == SubscriptionTier.standard,
                                isVip: false,
                                title: l10n.subscriptionStandardTitle,
                                price: _pricing!.standardPrice(
                                  yearly: _yearly,
                                  isArabic: l10n.isArabic,
                                  currencyLabel: l10n.currencyUnitLabel(
                                    _pricing!.currencyCode,
                                  ),
                                  periodLabel: _yearly
                                      ? l10n.subscriptionPricePeriodYear
                                      : l10n.subscriptionPricePeriodMonth,
                                ),
                                originalPrice: _pricing!.standardOriginalPrice(
                                  yearly: _yearly,
                                  isArabic: l10n.isArabic,
                                  currencyLabel: l10n.currencyUnitLabel(
                                    _pricing!.currencyCode,
                                  ),
                                  periodLabel: _yearly
                                      ? l10n.subscriptionPricePeriodYear
                                      : l10n.subscriptionPricePeriodMonth,
                                ),
                                discountBadge: l10n.subscriptionDiscountBadge,
                                features: [
                                  l10n.subscriptionStandardF1,
                                  l10n.subscriptionStandardF2,
                                  l10n.subscriptionStandardF3,
                                  l10n.subscriptionStandardF4,
                                  l10n.subscriptionStandardF5,
                                ],
                                onTap: () => setState(
                                  () => _selected = SubscriptionTier.standard,
                                ),
                              ),
                              const SizedBox(height: SeraColors.spacingSm + 4),
                              _PlanCard(
                                selected: _selected == SubscriptionTier.vip,
                                isVip: true,
                                title: l10n.subscriptionVipTitle,
                                price: _pricing!.vipPrice(
                                  yearly: _yearly,
                                  isArabic: l10n.isArabic,
                                  currencyLabel: l10n.currencyUnitLabel(
                                    _pricing!.currencyCode,
                                  ),
                                  periodLabel: _yearly
                                      ? l10n.subscriptionPricePeriodYear
                                      : l10n.subscriptionPricePeriodMonth,
                                ),
                                originalPrice: _pricing!.vipOriginalPrice(
                                  yearly: _yearly,
                                  isArabic: l10n.isArabic,
                                  currencyLabel: l10n.currencyUnitLabel(
                                    _pricing!.currencyCode,
                                  ),
                                  periodLabel: _yearly
                                      ? l10n.subscriptionPricePeriodYear
                                      : l10n.subscriptionPricePeriodMonth,
                                ),
                                discountBadge: l10n.subscriptionDiscountBadge,
                                badge: l10n.subscriptionVipBadge,
                                features: [
                                  l10n.subscriptionVipF1,
                                  l10n.subscriptionVipF2,
                                  l10n.subscriptionVipF3,
                                  l10n.subscriptionVipF4,
                                  l10n.subscriptionVipF5,
                                  l10n.subscriptionVipF6,
                                ],
                                onTap: () => setState(
                                  () => _selected = SubscriptionTier.vip,
                                ),
                              ),
                            ],
                            const SizedBox(height: SeraColors.spacingMd),
                            FilledButton(
                              onPressed: _startingCheckout
                                  ? null
                                  : _startPaymobCheckout,
                              style: FilledButton.styleFrom(
                                // minHeight only so 2-line Arabic CTAs can grow.
                                minimumSize: const Size(0, 52),
                                backgroundColor:
                                    _selected == SubscriptionTier.vip
                                    ? SeraColors.darkSage
                                    : SeraColors.sageGreen,
                                foregroundColor: SeraColors.onPrimary,
                              ),
                              child: _startingCheckout
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: SeraColors.onPrimary,
                                      ),
                                    )
                                  : Text(
                                      _selected == SubscriptionTier.vip
                                          ? l10n.subscriptionChooseVip
                                          : l10n.subscriptionChooseStandard,
                                      softWrap: true,
                                      maxLines: 2,
                                      textAlign: TextAlign.center,
                                    ),
                            ),
                            const SizedBox(height: SeraColors.spacingLg),
                            Text(
                              l10n.subscriptionPromoTitle,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: SeraColors.blushPinkDeep,
                              ),
                            ),
                            const SizedBox(height: SeraColors.spacingSm),
                            TextField(
                              controller: _promoController,
                              textCapitalization: TextCapitalization.characters,
                              decoration: InputDecoration(
                                hintText: l10n.subscriptionPromoHint,
                                filled: true,
                                fillColor: SeraColors.inputFill,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    SeraColors.radiusSm,
                                  ),
                                  borderSide: BorderSide.none,
                                ),
                                errorText: _promoError,
                              ),
                            ),
                            const SizedBox(height: SeraColors.spacingSm),
                            OutlinedButton(
                              onPressed: _activatingPromo
                                  ? null
                                  : _activatePromo,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                foregroundColor: SeraColors.sageGreenDeep,
                                side: const BorderSide(
                                  color: SeraColors.sageGreen,
                                ),
                              ),
                              child: _activatingPromo
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(l10n.subscriptionPromoActivate),
                            ),
                            if (profile.hasActivePaidSubscription) ...[
                              const SizedBox(height: SeraColors.spacingMd),
                              Text(
                                l10n.subscriptionActiveLabel(
                                  profile.subscriptionTier.name,
                                  profile.subscriptionExpiresAt,
                                ),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: SeraColors.sageGreenDeep,
                                ),
                              ),
                            ],
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BillingToggle extends StatelessWidget {
  const _BillingToggle({
    required this.yearly,
    required this.onChanged,
    required this.monthlyLabel,
    required this.yearlyLabel,
  });

  final bool yearly;
  final ValueChanged<bool> onChanged;
  final String monthlyLabel;
  final String yearlyLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: SeraColors.blushPinkLight.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ToggleChip(
              label: monthlyLabel,
              selected: !yearly,
              onTap: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _ToggleChip(
              label: yearlyLabel,
              selected: yearly,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? SeraColors.surfaceWhite : Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: selected
                  ? SeraColors.blushPinkDeep
                  : SeraColors.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.selected,
    required this.isVip,
    required this.title,
    required this.price,
    required this.features,
    required this.onTap,
    this.originalPrice,
    this.discountBadge,
    this.badge,
  });

  final bool selected;
  final bool isVip;
  final String title;
  final String price;
  final String? originalPrice;
  final String? discountBadge;
  final List<String> features;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = isVip
        ? (selected
              ? SeraColors.vipGold
              : SeraColors.darkSage.withValues(alpha: 0.45))
        : (selected
              ? SeraColors.sageGreen
              : SeraColors.sageGreen.withValues(alpha: 0.4));

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(SeraColors.radiusCard),
      child: InkWell(
        borderRadius: BorderRadius.circular(SeraColors.radiusCard),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: SeraColors.cardPadding,
          decoration: BoxDecoration(
            gradient: isVip
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      SeraColors.vipGoldSoft,
                      SeraColors.cream,
                      SeraColors.sageGreenLight.withValues(alpha: 0.85),
                    ],
                  )
                : null,
            color: isVip
                ? null
                : SeraColors.surfaceWhite.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(SeraColors.radiusCard),
            border: Border.all(color: borderColor, width: isVip ? 2 : 1.4),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: (isVip
                              ? SeraColors.vipGold
                              : SeraColors.primaryPink)
                          .withValues(alpha: 0.22),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                    if (isVip)
                      BoxShadow(
                        color: SeraColors.darkSage.withValues(alpha: 0.10),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                  ]
                : (isVip ? SeraColors.softShadow : null),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: SeraColors.darkSage,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (discountBadge != null)
                    Container(
                      margin: const EdgeInsetsDirectional.only(end: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: SeraColors.safeGreenBg,
                        borderRadius: BorderRadius.circular(
                          SeraColors.radiusButton,
                        ),
                      ),
                      child: Text(
                        discountBadge!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: SeraColors.darkSage,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  if (badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            SeraColors.vipGold,
                            SeraColors.darkSage,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(
                          SeraColors.radiusButton,
                        ),
                      ),
                      child: Text(
                        badge!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: SeraColors.onPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color: isVip && selected
                        ? SeraColors.vipGold
                        : (isVip ? SeraColors.darkSage : borderColor),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (originalPrice != null) ...[
                Text(
                  originalPrice!,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: SeraColors.textSecondary,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: SeraColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
              ],
              Text(
                price,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: SeraColors.darkSage,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: SeraColors.spacingSm),
              ...features.map(
                (feature) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.check_circle_rounded,
                          size: 17,
                          color: isVip
                              ? SeraColors.vipGold
                              : SeraColors.sageGreen,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          feature,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: SeraColors.textBody,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

class _ActivatedSubscriptionCard extends StatelessWidget {
  const _ActivatedSubscriptionCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SeraColors.spacingMd),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            SeraColors.vipGoldSoft,
            SeraColors.sageGreenLight.withValues(alpha: 0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(SeraColors.radiusCard),
        border: Border.all(
          color: SeraColors.darkSage.withValues(alpha: 0.35),
          width: 1.4,
        ),
        boxShadow: SeraColors.softShadow,
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_rounded, color: SeraColors.vipGold),
          const SizedBox(width: SeraColors.spacingSm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.titleMedium?.copyWith(
                color: SeraColors.darkSage,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
