import 'dart:ui';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../l10n/app_localizations.dart';

/// Shared prompt shown when a signer is required for an action.
void showLoginPrompt(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) => BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: AlertDialog(
        icon: Icon(
          PhosphorIcons.lockKey,
          size: 48,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(
          AppLocalizations.of(context)!.loginRegistrationRequired,
          textAlign: TextAlign.center,
        ),
        content: Text(
          AppLocalizations.of(context)!.pleaseLoginToInteract,
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              context.push('/onboarding');
            },
            child: Text(AppLocalizations.of(context)!.loginRegister),
          ),
        ],
      ),
    ),
  );
}
