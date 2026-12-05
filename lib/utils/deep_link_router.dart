import 'package:flutter/foundation.dart';

enum DeepLinkActionType { addTransaction, startVoice, home }

class DeepLinkAction {
  final DeepLinkActionType type;
  final String? category;

  const DeepLinkAction(this.type, {this.category});

  static const home = DeepLinkAction(DeepLinkActionType.home);
}

/// Router murni untuk deep link home widget.
class DeepLinkRouter {
  DeepLinkRouter._();

  static const scheme = 'expensetracker';
  static const allowedHosts = {'add', 'voice'};

  static DeepLinkAction parse(Uri? uri) {
    if (uri == null) return DeepLinkAction.home;

    final normalizedScheme = uri.scheme.toLowerCase();
    final host = uri.host.toLowerCase();

    if (normalizedScheme != scheme) {
      debugPrint(
        '[DeepLink] fallback: skema tidak dikenal '
        '(scheme=$normalizedScheme, host=$host)',
      );
      return DeepLinkAction.home;
    }

    if (!allowedHosts.contains(host)) {
      debugPrint('[DeepLink] fallback: host tidak dikenal (host=$host)');
      return DeepLinkAction.home;
    }

    switch (host) {
      case 'add':
        if (uri.queryParameters['voice'] == 'true') {
          return const DeepLinkAction(DeepLinkActionType.startVoice);
        }
        final category = uri.queryParameters['category'];
        return DeepLinkAction(
          DeepLinkActionType.addTransaction,
          category: category == 'empty' ? null : category,
        );
      case 'voice':
        return const DeepLinkAction(DeepLinkActionType.startVoice);
      default:
        debugPrint('[DeepLink] fallback: host tidak ditangani (host=$host)');
        return DeepLinkAction.home;
    }
  }
}
