// 隐私与分享: local configuration export and credential recovery.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/android_features.dart';
import '../../state/credential_recovery.dart';
import '../phone/phone_control_screen.dart';
import '../share_code/profile_share_sheet.dart';
import '../shell/page_frame.dart';
import 'credential_recovery_dialog.dart';
import 'settings_widgets.dart';

class PrivacyPage extends ConsumerWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return AppPage.list(
      title: l10n.hubPrivacy,
      children: [
        SettingsSection(
          title: l10n.hubPrivacySharing,
          children: [SettingsTile(spot: Spots.shareConfig, onTap: () => unawaited(showShareProfileSheet(context)))],
        ),
        if (ref.watch(credentialsUnreadableProvider).value ?? false)
          SettingsSection(
            title: l10n.harmonyCredentialsSection,
            children: [
              SettingsTile(
                title: l10n.harmonyCredentialsClear,
                subtitle: l10n.harmonyCredentialsUnreadable,
                danger: true,
                onTap: () => unawaited(confirmCredentialRecovery(context, ref)),
              ),
            ],
          ),
        if (ref.watch(operatingSystemProvider) == 'android')
          SettingsSection(
            title: l10n.phoneLocalOcrTitle,
            footer: Text('${l10n.phoneLocalOcrDisclosure}\n\n${l10n.phoneLocalOcrDetails}'),
            children: [
              SettingsTile(
                title: l10n.phoneLocalOcrTitle,
                onTap: () => unawaited(
                  Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: (_) => const PhoneControlScreen())),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
