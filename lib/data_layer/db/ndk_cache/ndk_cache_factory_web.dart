import 'package:ndk/domain_layer/entities/wallet/wallet.dart';
import 'package:ndk/domain_layer/entities/wallet/wallet_transaction.dart';
import 'package:ndk/domain_layer/entities/wallet/wallet_type.dart';
import 'package:ndk/domain_layer/repositories/wallets_repo.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_sembast/ndk_sembast.dart';
import 'package:sembast_web/sembast_web.dart';

Future<CacheManager> createNdkCacheManager() async {
  final Database database = await databaseFactoryWeb.openDatabase(
    'camelus_ndk_cache.db',
  );

  final walletsRepo = SembastWalletsRepo(database);
  await walletsRepo.initializeWalletDefaults();

  return MyCombinedDb(database, walletsRepo: walletsRepo);
}

/// Combines the NDK cache and wallet storage on the same Sembast database.
class MyCombinedDb extends SembastCacheManager implements WalletsRepo {
  final WalletsRepo _walletsRepo;

  MyCombinedDb(Database database, {required WalletsRepo walletsRepo})
    : _walletsRepo = walletsRepo,
      super(database);

  @override
  Future<List<Wallet>> getWallets({List<String>? ids}) {
    return _walletsRepo.getWallets(ids: ids);
  }

  @override
  Future<Wallet> getWallet(String id) {
    return _walletsRepo.getWallet(id);
  }

  @override
  Future<void> storeWallet(Wallet wallet) {
    return _walletsRepo.storeWallet(wallet);
  }

  @override
  Future<void> removeWallet(String walletId) {
    return _walletsRepo.removeWallet(walletId);
  }

  @override
  String? getDefaultWalletIdForReceiving() {
    return _walletsRepo.getDefaultWalletIdForReceiving();
  }

  @override
  String? getDefaultWalletIdForSending() {
    return _walletsRepo.getDefaultWalletIdForSending();
  }

  @override
  void setDefaultWalletForReceiving(String? walletId) {
    _walletsRepo.setDefaultWalletForReceiving(walletId);
  }

  @override
  void setDefaultWalletForSending(String? walletId) {
    _walletsRepo.setDefaultWalletForSending(walletId);
  }

  @override
  Future<List<WalletTransaction>> getTransactions({
    int? limit,
    int? offset,
    String? walletId,
    String? unit,
    WalletType? walletType,
  }) {
    return _walletsRepo.getTransactions(
      limit: limit,
      offset: offset,
      walletId: walletId,
      unit: unit,
      walletType: walletType,
    );
  }

  @override
  Future<void> saveTransactions(List<WalletTransaction> transactions) {
    return _walletsRepo.saveTransactions(transactions);
  }

  @override
  Future<void> removeTransactions(List<String>? transactionIds) {
    return _walletsRepo.removeTransactions(transactionIds);
  }
}
