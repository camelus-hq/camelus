import 'dart:async';
import 'dart:math';

import 'package:camelus/l10n/app_localizations.dart';
import 'package:camelus/presentation_layer/components/full_screen_loading.dart';
import 'package:camelus/presentation_layer/components/responsive_center.dart';
import 'package:camelus/presentation_layer/providers/messaging/dm_conversations_provider.dart';
import 'package:camelus/presentation_layer/providers/ndk_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../config/default_blossom.dart';
import '../../../../config/default_relays.dart';
import '../../../../domain_layer/entities/generated_private_key.dart';
import '../../../../domain_layer/entities/key_pair.dart';
import '../../../../domain_layer/entities/nip_65.dart';
import '../../../../domain_layer/entities/onboarding_user_info.dart';
import '../../../../domain_layer/entities/stored_account.dart';
import '../../../../domain_layer/entities/user_metadata.dart';
import '../../../../domain_layer/usecases/app_auth.dart';
import '../../../../domain_layer/usecases/generate_private_key.dart';
import '../../../atoms/long_button.dart';
import '../../../atoms/mnemonic_grid.dart';
import '../../../atoms/terms_acceptance.dart';
import '../../../providers/file_upload_provider.dart';
import '../../../providers/following_contact_state_provider.dart';
import '../../../providers/inbox_outbox_provider.dart';
import '../../../providers/metadata_provider.dart';
import '../../../providers/signer_provider.dart';

class OnboardingDone extends ConsumerStatefulWidget {
  final Function() submitCallback;
  final Function? onPressedBack;

  final OnboardingUserInfo userInfo;

  const OnboardingDone({
    super.key,
    required this.submitCallback,
    required this.userInfo,
    this.onPressedBack,
  });
  @override
  ConsumerState<OnboardingDone> createState() => _OnboardingDoneState();
}

class _OnboardingDoneState extends ConsumerState<OnboardingDone>
    with AutomaticKeepAliveClientMixin {
  bool _termsAndConditions = false;
  bool _isVisible = false;
  bool _isLoading = false;
  bool _copied = false;
  Timer? _copiedTimer;
  double _loadingOpacity = 0.0;

  // Stepping back and returning must not generate a key the user never saved.
  @override
  bool get wantKeepAlive => true;

  late List<String> loadingTexts;

  void _toggleVisibility() {
    setState(() {
      _isVisible = !_isVisible;
    });
  }

  late GeneratedPrivateKey _privateKey;

  void _generateKey() {
    _copiedTimer?.cancel();
    setState(() {
      _privateKey = GeneratePrivateKey.generateKey();
      _copied = false;
    });
  }

  void _copyKey() {
    final clipData =
        """
Public Key:
${_privateKey.publicKeyHr}


Private Key:
${_privateKey.privKeyHr}


SeedPhrase:
${_privateKey.mnemonicSentence}
    """;

    Clipboard.setData(ClipboardData(text: clipData));

    _copiedTimer?.cancel();
    setState(() => _copied = true);
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Future<void> _broadcastAcc() async {
    String? uploadedPicture;
    String? uploadedBanner;

    final metadataP = ref.read(metadataProvider);

    final myContactListNotifier = ref.read(
      contactListStateProvider(_privateKey.publicKey).notifier,
    );

    final inboxOutboxP = ref.read(inboxOutboxProvider);
    final fileUploadP = ref.read(fileUploadProvider);

    // set nip65 - inbox/outbox
    final Nip65 myNip65 = Nip65(
      pubKey: _privateKey.publicKey,
      createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      relays: defaultAccountCreationRelays,
    );

    /// broadcast nip65
    await inboxOutboxP.setNip65data(myNip65);

    /// broadcast blossom servers
    await fileUploadP.setFileUploadServers(defaultBlossomServers);

    if (widget.userInfo.picture != null) {
      setState(() {
        // add to start
        loadingTexts.insert(
          0,
          AppLocalizations.of(context)!.uploadingProfilePicture,
        );
      });

      try {
        final picResults = await fileUploadP.uploadImage(
          widget.userInfo.picture!,
        );
        uploadedPicture = picResults
            .where((e) => e.descriptor?.url.isNotEmpty == true)
            .firstOrNull
            ?.descriptor
            ?.url;
      } catch (e) {
        // log error but continue
        if (kDebugMode) {
          print('Error uploading profile picture: $e');
        }
      }
    }

    if (widget.userInfo.banner != null) {
      try {
        final bannerResults = await fileUploadP.uploadImage(
          widget.userInfo.banner!,
        );
        uploadedBanner = bannerResults
            .where((e) => e.descriptor?.url.isNotEmpty == true)
            .firstOrNull
            ?.descriptor
            ?.url;
      } catch (e) {
        // log error but continue
        if (kDebugMode) {
          print('Error uploading banner: $e');
        }
      }
    }

    final UserMetadata userMetadata = UserMetadata(
      eventId: '',
      lastFetch: 0,
      pubkey: _privateKey.publicKey,
      name: widget.userInfo.name,
      picture: uploadedPicture,
      banner: uploadedBanner,
      about: widget.userInfo.about,
      pronouns: widget.userInfo.pronouns,
      website: widget.userInfo.website,
      nip05: widget.userInfo.nip05,
      lud06: widget.userInfo.lud06,
      lud16: widget.userInfo.lud16,
    );

    await metadataP.broadcastMetadata(userMetadata);
    await myContactListNotifier.setContacts(widget.userInfo.followPubkeys);
    return Future.value();
  }

  @override
  void initState() {
    super.initState();
    _generateKey();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    loadingTexts = [
      AppLocalizations.of(context)!.settingUpYourAccount,
      AppLocalizations.of(context)!.followingPeople,
      AppLocalizations.of(context)!.movingData,
      AppLocalizations.of(context)!.cleaningUp,
    ];
  }

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    setState(() {
      _isLoading = true;
      _loadingOpacity = 1.0;
    });

    final myKeyPair = KeyPair(
      privateKey: _privateKey.privateKey,
      publicKey: _privateKey.publicKey,
      privateKeyHr: _privateKey.privKeyHr,
      publicKeyHr: _privateKey.publicKeyHr,
    );

    // create stored account
    final storedAccount = LocalStorageAccount(
      loginType: LoginType.privateKey,
      pubkey: myKeyPair.publicKey,
      keyPair: myKeyPair,
    );

    await AppAuth.addStoredAccount(account: storedAccount, setActive: true);
    final startupData = await AppAuth.getStartupAccountData();
    await AppAuth.loginWithStoredAccount(
      startupAccountData: startupData,
      signerNoti: ref.read(signerProvider.notifier),
      ndk: ref.read(ndkProvider),
    );

    // Start DM subscription
    ref.read(dmConversationsProvider);

    await _broadcastAcc();

    if (!mounted) return;

    // naviage to home
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: ResponsiveCenter(
        maxWidth: 800,
        child: Stack(
          children: [
            AnimatedOpacity(
              duration: const Duration(seconds: 3),
              opacity: max(1 - _loadingOpacity, 0.07),
              curve: Curves.easeOut,
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                if (widget.onPressedBack != null)
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: IconButton(
                                      icon: Icon(
                                        PhosphorIcons.arrowLeft,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                      onPressed: _isLoading
                                          ? null
                                          : () => widget.onPressedBack!(),
                                    ),
                                  ),
                                Text(
                                  l10n.recoveryPhrase,
                                  style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.recoveryPhraseWarning,
                              textAlign: TextAlign.center,
                            ),
                            Padding(
                              padding: const EdgeInsets.all(10.0),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Theme.of(context)
                                          .colorScheme
                                          .surface,
                                      foregroundColor: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                    onPressed: () {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          duration: const Duration(seconds: 2),
                                          content: Text(
                                            l10n.newSeedPhraseGenerated,
                                          ),
                                        ),
                                      );
                                      _generateKey();
                                    },
                                    icon: const Icon(Icons.refresh),
                                    label: Text(l10n.regenerate),
                                  ),
                                  const SizedBox(width: 5),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Theme.of(context)
                                          .colorScheme
                                          .inverseSurface,
                                      foregroundColor: Theme.of(context)
                                          .colorScheme
                                          .surface,
                                    ),
                                    onPressed: _copyKey,
                                    icon: Icon(
                                      _copied ? Icons.check : Icons.copy,
                                    ),
                                    label: Text(l10n.copy),
                                  ),
                                  const SizedBox(width: 5),
                                  IconButton(
                                    onPressed: _toggleVisibility,
                                    icon: Icon(
                                      _isVisible
                                          ? Icons.visibility
                                          : Icons.visibility_off,
                                    ),
                                    tooltip: _isVisible
                                        ? l10n.hideWords
                                        : l10n.showWords,
                                  ),
                                ],
                              ),
                            ),
                            MnemonicSentenceGrid(
                              words: _privateKey.mnemonicWords,
                              isVisible: _isVisible,
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Fixed bottom section
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TermsAcceptance(
                          value: _termsAndConditions,
                          onChanged: (value) {
                            setState(() {
                              _termsAndConditions = value;
                            });
                          },
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 40,
                          child: longButton(
                            name: l10n.publishAccount,
                            inverted: true,
                            disabled: !_termsAndConditions,
                            onPressed: () => _onSubmit(),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_isLoading)
              AnimatedOpacity(
                opacity: _loadingOpacity,
                curve: Curves.easeInOut,
                duration: const Duration(seconds: 2),
                child: _isLoading
                    ? Center(
                        child: FullScreenLoading(
                          loadingTexts: loadingTexts,
                          updateState: (function) => {},
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );
  }
}
