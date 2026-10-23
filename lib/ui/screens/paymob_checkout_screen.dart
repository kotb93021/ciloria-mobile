import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/profile_provider.dart';
import '../theme.dart';

/// Result returned to [SubscriptionScreen] after WebView closes.
enum PaymobCheckoutResult {
  success,
  cancelled,
  failed,
}

class PaymobCheckoutScreen extends StatefulWidget {
  const PaymobCheckoutScreen({
    super.key,
    required this.iframeUrl,
  });

  final String iframeUrl;

  @override
  State<PaymobCheckoutScreen> createState() => _PaymobCheckoutScreenState();
}

class _PaymobCheckoutScreenState extends State<PaymobCheckoutScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) {
              setState(() => _loading = true);
            }
          },
          onPageFinished: (_) {
            if (mounted) {
              setState(() => _loading = false);
            }
          },
          onNavigationRequest: (request) {
            _maybeHandlePaymentReturn(request.url);
            return NavigationDecision.navigate;
          },
          onUrlChange: (change) {
            final url = change.url;
            if (url != null) {
              _maybeHandlePaymentReturn(url);
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.iframeUrl));
  }

  /// Only treat final Paymob return pages as payment outcomes.
  /// Intermediate 3DS / bank redirects often include `success=false`.
  bool _isFinalPaymentReturn(Uri uri) {
    final path = uri.path.toLowerCase();
    final params = uri.queryParameters;
    if (!params.containsKey('success')) {
      return false;
    }
    // Still pending — wait for the definitive redirect.
    if (params['pending']?.toLowerCase() == 'true') {
      return false;
    }

    final isOurReturn = path.contains('/api/v1/payments/return') ||
        path.contains('/payments/return');
    final isPostPay = path.contains('post_pay');
    final hasTxnMarkers = params.containsKey('hmac') &&
        (params.containsKey('id') ||
            params.containsKey('txn_response_code') ||
            params.containsKey('order') ||
            params.containsKey('order_id'));

    return isOurReturn || isPostPay || hasTxnMarkers;
  }

  Future<void> _maybeHandlePaymentReturn(String url) async {
    if (_finishing) {
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !_isFinalPaymentReturn(uri)) {
      return;
    }

    _finishing = true;
    final paid = uri.queryParameters['success']?.toLowerCase() == 'true';

    if (!paid) {
      if (mounted) {
        Navigator.of(context).pop(PaymobCheckoutResult.failed);
      }
      return;
    }

    final token = context.read<AuthProvider>().token;
    final languageCode =
        context.read<LanguageProvider>().locale.languageCode;
    if (token != null) {
      // Give redirect/webhook a short moment, then sync from backend.
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted) {
        return;
      }
      // Retry briefly — activation may land via redirect or webhook.
      for (var attempt = 0; attempt < 4; attempt++) {
        await context.read<ProfileProvider>().syncSubscriptionFromServer(
              token: token,
              languageCode: languageCode,
            );
        final profile = context.read<ProfileProvider>();
        if (profile.isPremium) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 800));
        if (!mounted) {
          return;
        }
      }
    }

    if (mounted) {
      Navigator.of(context).pop(PaymobCheckoutResult.success);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.subscriptionPayTitle),
        leading: IconButton(
          tooltip: l10n.semanticsClosePayment,
          icon: Icon(
            Icons.close,
            semanticLabel: l10n.semanticsClosePayment,
          ),
          onPressed: () =>
              Navigator.of(context).pop(PaymobCheckoutResult.cancelled),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading)
            const ColoredBox(
              color: SeraColors.offWhite,
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
