import 'dart:ui';

import 'package:camelus/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/login_prompt.dart';
import '../../atoms/long_button.dart';
import '../../providers/ndk_provider.dart';
import '../write_post.dart';

class NostrSideMenuPostButton extends ConsumerWidget {
  const NostrSideMenuPostButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ndk = ref.watch(ndkProvider);
    final canSign = !ndk.accounts.cannotSign;

    return SizedBox(
      width: double.infinity,
      height: 40,
      child: longButton(
        inverted: true,
        name: AppLocalizations.of(context)!.post,
        onPressed: () {
          if (!canSign) {
            // Show login dialog instead
            showLoginPrompt(context);

            return;
          }

          showModalBottomSheet(
            isScrollControlled: true,
            elevation: 10,
            isDismissible: false,
            context: context,
            builder: (context) => BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: const WritePost(),
              ),
            ),
          );
        },
      ),
    );
  }
}
