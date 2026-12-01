import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ndk/data_layer/repositories/signers/nip46_event_signer.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_flutter/ndk_flutter.dart';

import '../../domain_layer/entities/stored_account.dart';

/// Stores account material in `flutter_secure_storage` and creates NDK signers.
///
/// This is an adapter: credentials never live in the domain layer.
class AppAuth {
  static const accountStorageKey = kDebugMode
      ? "DEV_storedAccounts"
      : "storedAccounts";
  static const activeAccountPubkeyStorageKey = kDebugMode
      ? "DEV_activeAccountPubkey"
      : "activeAccountPubkey";

  static FlutterSecureStorage secureStorage = const FlutterSecureStorage();
  static final nip55Signer = Nip55Signer();

  static Future<bool> isAmberInstalled() => nip55Signer.isAppInstalled();

  /// Registers with Amber and returns the authenticated public key.
  static Future<String> amberRegisterPubkey() async {
    final signer = await amberRegister();
    return signer.publicKey;
  }

  static Future<String> connectWebExtension() async {
    final signer = Nip07EventSigner();
    await signer.getPublicKeyAsync();
    final pubkey = signer.cachedPublicKey;
    if (pubkey == null || pubkey.isEmpty) {
      throw Exception('Could not retrieve public key from extension');
    }
    return pubkey;
  }

  /// logs in with amber and sets the storage flag for amber
  static Future<Nip55EventSigner> amberRegister() async {
    final amberSigner = await _amberRegisterPopup();
    await secureStorage.write(key: "amber", value: amberSigner.publicKey);

    return amberSigner;
  }

  static Future<Nip55EventSigner> _amberRegisterPopup() async {
    final installed = await nip55Signer.isAppInstalled();
    if (!installed) {
      throw Exception('Nip55Signer is not installed');
    }
    final amberValue = await nip55Signer.getPublicKey(
      permissions: [
        const Nip55Permission(type: "nip04_encrypt"),
        const Nip55Permission(type: "nip04_decrypt"),
        const Nip55Permission(type: "nip44_encrypt"),
        const Nip55Permission(type: "nip44_decrypt"),
        const Nip55Permission(type: "sign_event", kind: 0),
        const Nip55Permission(type: "sign_event", kind: 1),
        const Nip55Permission(type: "sign_event", kind: 2),
        const Nip55Permission(type: "sign_event", kind: 3),
        const Nip55Permission(type: "sign_event", kind: 4),
        const Nip55Permission(type: "sign_event", kind: 5),
        const Nip55Permission(type: "sign_event", kind: 6),
        const Nip55Permission(type: "sign_event", kind: 7),
        // nip 65
        const Nip55Permission(type: "sign_event", kind: 10002),
      ],
    );

    final npub = amberValue['signature'] ?? '';
    final pubkeyHex = Nip19.decode(npub);

    return Nip55EventSigner(publicKey: pubkeyHex, nip55Signer: nip55Signer);
  }

  static Future<Nip55EventSigner> _amberLogin(String amberPubkey) async {
    final installed = await nip55Signer.isAppInstalled();
    if (!installed) {
      throw Exception('Amber is not installed');
    }

    return Nip55EventSigner(publicKey: amberPubkey, nip55Signer: nip55Signer);
  }

  /// Tries to log in with stored account data.
  /// Returns the event signer if successful, null otherwise.
  static Future<EventSigner?> loginWithStoredAccount({
    required StartupAccountData startupAccountData,
    required Ndk ndk,
    required void Function(EventSigner) onSignerChanged,
  }) async {
    switch (startupAccountData.loginType) {
      case LoginType.privateKey:
        final keyPair = startupAccountData.account!.keyPair!;
        final signer = Bip340EventSigner(
          privateKey: keyPair.privateKey,
          publicKey: keyPair.publicKey,
        );
        ndk.accounts.loginExternalSigner(signer: signer);
        onSignerChanged(signer);

        return signer;
      case LoginType.amber:
        final amberPubkey = startupAccountData.account!.pubkey!;
        final amberSigner = await _amberLogin(amberPubkey);

        ndk.accounts.loginExternalSigner(signer: amberSigner);
        onSignerChanged(amberSigner);

        return amberSigner;

      case LoginType.bunkerConnection:
        final storedConnection = startupAccountData.account!.bunkerConnection;
        if (storedConnection == null) {
          return null;
        }

        try {
          final signer = Nip46EventSigner(
            eventSignerFactory: Bip340EventSignerFactory(),
            connection: BunkerConnection(
              privateKey: storedConnection.privateKey,
              remotePubkey: storedConnection.remotePubkey,
              relays: storedConnection.relays,
            ),
            requests: ndk.requests,
            broadcast: ndk.broadcast,
            cachedPublicKey: startupAccountData.account?.pubkey,
          );
          ndk.accounts.loginExternalSigner(signer: signer);

          onSignerChanged(signer);
          return signer;
        } catch (_) {
          return null;
        }

      case LoginType.readOnly:
        // For read-only accounts, use NDK's loginReadOnlyPubkey
        if (startupAccountData.account?.pubkey != null) {
          ndk.accounts.loginPublicKey(
            pubkey: startupAccountData.account!.pubkey!,
          );
        }
        return null;

      case LoginType.anon:
        return null;

      case LoginType.webExtension:
        if (!kIsWeb) return null;
        final webPubkey = startupAccountData.account?.pubkey;
        if (webPubkey == null) return null;
        final webSigner = Nip07EventSigner(cachedPublicKey: webPubkey);
        ndk.accounts.loginExternalSigner(signer: webSigner);
        onSignerChanged(webSigner);
        return webSigner;

      case LoginType.register:
        return null;
    }
  }

  static Future<StartupAccountData> getStartupAccountData() async {
    final activeAccountPubkey = await secureStorage.read(
      key: AppAuth.activeAccountPubkeyStorageKey,
    );
    final storedAccountsString = await secureStorage.read(
      key: AppAuth.accountStorageKey,
    );

    if (activeAccountPubkey == null || storedAccountsString == null) {
      return StartupAccountData(loginType: LoginType.anon);
    }

    final storedAccounts = jsonDecode(storedAccountsString) as List;
    final storedAccountsList = storedAccounts
        .map((e) => LocalStorageAccount.fromJson(e))
        .toList();

    LocalStorageAccount matchedAccount;
    try {
      matchedAccount = storedAccountsList.firstWhere(
        (account) => account.pubkey == activeAccountPubkey,
      );
    } catch (_) {
      // if no match found, use last account or register if list is empty
      matchedAccount = storedAccountsList.isNotEmpty
          ? storedAccountsList.last
          : LocalStorageAccount(loginType: LoginType.anon);
    }

    return StartupAccountData(
      loginType: matchedAccount.loginType,
      account: matchedAccount,
    );
  }

  static Future<void> addStoredAccount({
    required LocalStorageAccount account,
    bool setActive = true,
  }) async {
    final storedAccountsString = await secureStorage.read(
      key: AppAuth.accountStorageKey,
    );
    List<LocalStorageAccount> storedAccounts = [];
    if (storedAccountsString != null) {
      final storedAccountsJson = jsonDecode(storedAccountsString) as List;
      storedAccounts = storedAccountsJson
          .map((e) => LocalStorageAccount.fromJson(e))
          .toList();
    }
    storedAccounts.add(account);
    await secureStorage.write(
      key: AppAuth.accountStorageKey,
      value: jsonEncode(storedAccounts.map((e) => e.toJson()).toList()),
    );
    if (setActive && account.pubkey != null) {
      await secureStorage.write(
        key: AppAuth.activeAccountPubkeyStorageKey,
        value: account.pubkey!,
      );
    }
  }

  /// Deletes the keys from storage. Used to log out the user.
  static Future<void> clearAllAccounts() async {
    await secureStorage.delete(key: AppAuth.activeAccountPubkeyStorageKey);
    await secureStorage.delete(key: AppAuth.accountStorageKey);
  }
}
