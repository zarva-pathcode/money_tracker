import 'package:flutter/material.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:permission_handler/permission_handler.dart';

/// Banner jujur saat toggle notifikasi aktif tetapi izin OS belum diberikan.
class NotificationPermissionBanner extends StatelessWidget {
  final SettingsProvider settingsProvider;

  const NotificationPermissionBanner({
    super.key,
    required this.settingsProvider,
  });

  @override
  Widget build(BuildContext context) {
    if (!settingsProvider.hasActiveNotification ||
        settingsProvider.notificationWarningReason == null) {
      return const SizedBox.shrink();
    }

    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.amberTint,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.amberWarning.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.notifications_off_outlined,
                color: AppTheme.amberWarning,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aktif tanpa notifikasi',
                      style: textTheme.labelLarge?.copyWith(
                        color: AppTheme.deepInk,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      settingsProvider.notificationWarningReason!,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppTheme.slateText,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => openAppSettings(),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.electricCobalt,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                'Buka Pengaturan',
                style: textTheme.labelMedium?.copyWith(
                  color: AppTheme.electricCobalt,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
