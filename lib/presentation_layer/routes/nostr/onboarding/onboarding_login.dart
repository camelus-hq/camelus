import 'package:bip32_keys/bip32_keys.dart';
import 'package:camelus/l10n/app_localizations.dart';
import 'package:camelus/presentation_layer/atoms/long_button.dart';
import 'package:camelus/presentation_layer/components/responsive_center.dart';
import 'package:camelus/helpers/bip340.dart';
import 'package:camelus/helpers/helpers.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:hex/hex.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:bip39_mnemonic/bip39_mnemonic.dart';

import '../../../../domain_layer/entities/key_pair.dart';

import '../../../../domain_layer/entities/stored_account.dart';
import '../../../providers/app_auth_provider.dart';
import '../../../providers/messaging/dm_conversations_provider.dart';
import '../../../providers/signer_provider.dart';

class OnboardingLoginPage extends ConsumerStatefulWidget {
  final Function? onPressedBack;

  const OnboardingLoginPage({super.key, this.onPressedBack});
  @override
  ConsumerState<OnboardingLoginPage> createState() =>
      _OnboardingLoginPageState();
}

class _OnboardingLoginPageState extends ConsumerState<OnboardingLoginPage> {
  bool _termsAndConditions = false;

  KeyPair? myKeys;

  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();

  List<String> _userWords = [];
  String? mneonicError;
  String? _userNsec = "";

  void _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    //check if data starts not with with nsec
    if (data == null) {
      showPasteError();
      return;
    }
    _addWords(data.text!);
  }

  void showPasteError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context)!.invalidPrivateKeyOrSeedPhrase,
        ),
      ),
    );
  }

  bool _setNsec(String nsec) {
    try {
      var privkey = Helpers().decodeBech32(nsec)[0];
      var pubkey = Bip340().getPublicKey(privkey);
      var privKeyHr = nsec;
      var publicKeyHr = Helpers.encodeBech32(pubkey, 'npub');

      setState(() {
        myKeys = KeyPair(
          privateKey: privkey,
          publicKey: pubkey,
          privateKeyHr: privKeyHr,
          publicKeyHr: publicKeyHr,
        );
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  bool _getPrivkeyFromSeed(String seed) {
    try {
      final mnemonic3 = Mnemonic.fromSentence(seed, Language.english);

      // list int to bytes

      final Uint8List seedBytes = Uint8List.fromList(mnemonic3.entropy);
      final node = Bip32Keys.fromSeed(seedBytes);

      //  m/44'/1237'/<account>'/0/0
      final child = node.derivePath("m/44'/1237'/0'/0/0");

      final privkeyHex = HEX.encode(child.private!);

      var pubkey = Bip340().getPublicKey(privkeyHex);
      var privKeyHr = Helpers.encodeBech32(privkeyHex, 'nsec');
      var publicKeyHr = Helpers.encodeBech32(pubkey, 'npub');

      setState(() {
        myKeys = KeyPair(
          privateKey: privkeyHex,
          publicKey: pubkey,
          privateKeyHr: privKeyHr,
          publicKeyHr: publicKeyHr,
        );
      });
      return true;
    } catch (e) {
      setState(() {
        mneonicError = e.toString();
      });
      return false;
    }
  }

  Future<void> _onSubmit() async {
    if (!_termsAndConditions) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.pleaseReadAndAcceptTerms),
        ),
      );
      return;
    }

    if (_userWords.isNotEmpty) {
      _getPrivkeyFromSeed(_userWords.join(" "));
    }

    if (myKeys == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.pleaseImportPrivateKeyFirst,
          ),
        ),
      );
      return;
    }

    // create stored account
    final storedAccount = LocalStorageAccount(
      loginType: LoginType.privateKey,
      pubkey: myKeys!.publicKey,
      keyPair: myKeys,
    );

    await ref
        .read(appAuthProvider)
        .addStoredAccount(account: storedAccount, setActive: true);
    final startupData = await ref.read(appAuthProvider).getStartupAccountData();
    await ref
        .read(appAuthProvider)
        .loginWithStoredAccount(
          startupAccountData: startupData,
          onSignerChanged: (signer) =>
              ref.read(signerProvider.notifier).setSigner(signer),
        );

    // Start DM subscription
    ref.read(dmConversationsProvider);

    setState(() {});

    // ignore: use_build_context_synchronously
    context.go('/home');
  }

  bool _checkWord(String word) {
    const english = Language.english;

    return english.isValid(word);
  }

  void _addWords(String words) {
    List<String> wordList = words.split(' ');
    for (final word in wordList) {
      _addWord(word);
    }
    setState(() {
      _userWords = _userWords;
    });
    // clear textfield
    _inputController.clear();
  }

  void _addWord(String word) {
    word = word.toLowerCase();
    if (word.startsWith("nsec")) {
      setState(() {
        _userWords = [];
        _userNsec = word;
      });
      _setNsec(word);
      return;
    }
    setState(() {
      _userNsec = null;
    });

    if (word.startsWith("npub")) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: Duration(seconds: 20),
          showCloseIcon: true,
          content: Text(AppLocalizations.of(context)!.publicKeyErrorMessage),
        ),
      );
      return;
    }

    if (_checkWord(word)) {
      _userWords.add(word);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.wordNotValid(word)),
        ),
      );
    }

    mneonicError = null;
    if (_userWords.length == 12 || _userWords.length == 24) {
      _getPrivkeyFromSeed(_userWords.join(" "));
    }
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: null,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 700,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                onTap: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                },
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.all(30),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (widget.onPressedBack != null)
                              Row(
                                children: [
                                  IconButton(
                                    icon: Icon(
                                      PhosphorIcons.arrowLeft,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                    onPressed: () => widget.onPressedBack!(),
                                  ),
                                ],
                              ),
                            if (widget.onPressedBack == null)
                              const SizedBox(height: 20),

                            if (_userWords.isNotEmpty)
                              Column(
                                children: [
                                  Container(
                                    width: double.infinity,
                                    height: 200,
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .outline,
                                        width: 1,
                                      ),
                                    ),
                                    child: seedPhraseCheck(),
                                  ),
                                  const SizedBox(height: 5),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          mneonicError ?? "",
                                          style: TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .error,
                                            fontSize: 12,
                                          ),
                                        ),
                                        Text(
                                          "${_userWords.length}/${(_userWords.length <= 12 ? "12" : "24")}",
                                          style: TextStyle(
                                            color: (_userWords.length > 24)
                                                ? Theme.of(context)
                                                      .colorScheme
                                                      .error
                                                : Theme.of(context)
                                                      .colorScheme
                                                      .onSurface,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            if (_userWords.isEmpty)
                              SizedBox(
                                height: 200,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      AppLocalizations.of(context)!.login,
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                        fontSize: 40,
                                        fontFamily: "Poppins",
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            AnimatedOpacity(
                              opacity: (_userNsec != null && myKeys != null)
                                  ? 1
                                  : 0,
                              duration: const Duration(milliseconds: 300),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    AppLocalizations.of(context)!
                                        .yourPublicKeyIs,
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .outline,
                                        width: 1,
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: SizedBox(
                                        height: 40,
                                        child: Text(myKeys?.publicKeyHr ?? ""),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 15),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: TextField(
                                onSubmitted: (value) {
                                  _addWords(value);
                                },
                                focusNode: _inputFocusNode,
                                autofillHints: Language.english.list,
                                controller: _inputController,
                                enableIMEPersonalizedLearning: false,
                                textCapitalization: TextCapitalization.none,
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: AppLocalizations.of(context)!
                                      .enterSeedPhraseOrNsec,
                                  hintStyle: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    letterSpacing: 1.1,
                                  ),
                                  filled: true,
                                  fillColor: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerLow,
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(10),
                                    ),
                                    borderSide: BorderSide(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .outline,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(10),
                                    ),
                                    borderSide: BorderSide(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),
                                  ),
                                  errorBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(10),
                                    ),
                                    borderSide: BorderSide(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 15),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  SizedBox(
                                    height: 31,
                                    child: ElevatedButton(
                                      onPressed: () {
                                        _pasteFromClipboard();
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Theme.of(context)
                                            .colorScheme
                                            .surface,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          side: BorderSide(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            width: 1,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        AppLocalizations.of(context)!.paste,
                                        style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    height: 31,
                                    child: ElevatedButton(
                                      onPressed: () {
                                        _inputFocusNode.unfocus();
                                        _addWords(_inputController.text);
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          side: BorderSide(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            width: 1,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        AppLocalizations.of(context)!.add,
                                        style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .surface,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 50),

                            // checkbox to accept the privacy policy
                            const SizedBox(height: 15),

                            const Spacer(flex: 1),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Checkbox(
                                  value: _termsAndConditions,
                                  onChanged: (value) {
                                    setState(() {
                                      _termsAndConditions = value!;
                                    });
                                  },
                                ),
                                Text(
                                  AppLocalizations.of(context)!
                                      .iHaveReadAndAccept,
                                  style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface,
                                    fontSize: 12,
                                    fontWeight: FontWeight.normal,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    Uri url = Uri.parse(
                                      "https://camelus.app/terms/",
                                    );
                                    launchUrl(
                                      url,
                                      mode: LaunchMode.externalApplication,
                                    );
                                  },
                                  child: Text(
                                    AppLocalizations.of(context)!
                                        .termsAndConditions,
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 5),
                            GestureDetector(
                              onTap: () {
                                Uri url = Uri.parse(
                                  "https://camelus.app/privacy/",
                                );
                                launchUrl(
                                  url,
                                  mode: LaunchMode.externalApplication,
                                );
                              },
                              child: Text(
                                AppLocalizations.of(context)!.privacyPolicy,
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: SizedBox(
                                width: double.infinity,
                                height: 40,
                                child: longButton(
                                  name: AppLocalizations.of(context)!.login,
                                  inverted: true,
                                  onPressed: () => _onSubmit(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget seedPhraseCheck() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: GridView.count(
          crossAxisSpacing: 10,
          mainAxisSpacing: 5,
          crossAxisCount: 3,
          childAspectRatio: (20 / 9),
          dragStartBehavior: DragStartBehavior.start,
          children: List.generate(_userWords.length, (index) {
            return LongPressDraggable<int>(
              data: index,
              feedback: Material(
                color: Colors.transparent,
                child: Center(
                  child: Container(
                    width: 100,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outline,
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            (index + 1).toString(),
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _userWords[index],
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              child: DragTarget<int>(
                builder:
                    (
                      BuildContext context,
                      List<int?> candidateData,
                      List<dynamic> rejectedData,
                    ) {
                      return Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              (index + 1).toString(),
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _userWords[index],
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                onWillAcceptWithDetails: (data) => data.data != index,
                onAcceptWithDetails: (data) {
                  setState(() {
                    String temp = _userWords[data.data];
                    _userWords[data.data] = _userWords[index];
                    _userWords[index] = temp;
                  });
                },
              ),
            );
          }),
        ),
      ),
    );
  }
}
