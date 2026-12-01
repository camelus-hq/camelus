import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ndk/ndk.dart';

import '../../data_layer/data_sources/app_auth_data_source.dart';
import '../../domain_layer/entities/stored_account.dart';
import 'ndk_provider.dart';

/// Composition seam for account storage and signer creation.
///
/// Widgets and lifecycle code use this provider instead of importing the
/// secure-storage adapter directly.
final appAuthProvider = Provider<AppAuthController>((ref) {
  final ndk = ref.watch(ndkProvider);
  return AppAuthController(ndk: ndk);
});

class AppAuthController {
  final Ndk _ndk;

  AppAuthController({required Ndk ndk}) : _ndk = ndk;

  Future<StartupAccountData> getStartupAccountData() =>
      AppAuth.getStartupAccountData();

  Future<void> addStoredAccount({
    required LocalStorageAccount account,
    bool setActive = true,
  }) => AppAuth.addStoredAccount(account: account, setActive: setActive);

  Future<void> clearAllAccounts() => AppAuth.clearAllAccounts();

  Future<bool> isAmberInstalled() => AppAuth.isAmberInstalled();

  Future<String> amberRegister() => AppAuth.amberRegisterPubkey();

  Future<String> connectWebExtension() => AppAuth.connectWebExtension();

  Future<EventSigner?> loginWithStoredAccount({
    required StartupAccountData startupAccountData,
    required void Function(EventSigner) onSignerChanged,
  }) {
    return AppAuth.loginWithStoredAccount(
      startupAccountData: startupAccountData,
      ndk: _ndk,
      onSignerChanged: onSignerChanged,
    );
  }
}
