import 'package:flutter/material.dart';

// Ag bekleyen her ekranda ayni uc durum (docs/05, NFR-03). Ekranlar kendi gostergesini cizmez, bunlari kullanir.

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message = 'Yükleniyor…'});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return _CenteredMessage(
      icon: Icons.error_outline,
      iconColor: Theme.of(context).colorScheme.error,
      message: message,
      action: onRetry == null
          ? null
          : OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Tekrar dene')),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.message, this.icon = Icons.inbox_outlined, this.actionLabel, this.onAction});
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return _CenteredMessage(
      icon: icon,
      message: message,
      action: actionLabel == null || onAction == null
          ? null
          : FilledButton(onPressed: onAction, child: Text(actionLabel!)),
    );
  }
}

/// Future/Stream sonucunu yukleniyor / hata / bos / veri durumlarindan birine cevirir.
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({
    super.key,
    required this.snapshot,
    required this.builder,
    this.isEmpty,
    this.emptyMessage = 'Burada henüz bir şey yok.',
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyActionLabel,
    this.onEmptyAction,
    this.onRetry,
  });

  final AsyncSnapshot<T> snapshot;
  final Widget Function(BuildContext context, T data) builder;
  final bool Function(T data)? isEmpty;
  final String emptyMessage;
  final IconData emptyIcon;

  /// Bos durumda ne yapilacagini gosteren dugme ('İlk bölümünü ekle'); ikisi birlikte verilmeli.
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    // Ham hata metni kullaniciya gosterilmez (Firebase ic mesajlari Ingilizce ve teknik).
    if (snapshot.hasError) {
      return ErrorView(message: 'Veriler yüklenemedi. İnternet bağlantını kontrol edip tekrar dene.', onRetry: onRetry);
    }
    if (!snapshot.hasData) return const LoadingView();
    final data = snapshot.data as T;
    if (isEmpty != null && isEmpty!(data)) {
      return EmptyView(message: emptyMessage, icon: emptyIcon, actionLabel: emptyActionLabel, onAction: onEmptyAction);
    }
    return builder(context, data);
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({required this.icon, required this.message, this.iconColor, this.action});
  final IconData icon;
  final String message;
  final Color? iconColor;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: iconColor ?? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
