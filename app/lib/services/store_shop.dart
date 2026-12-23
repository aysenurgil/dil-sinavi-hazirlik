import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import 'config.dart';
import 'services.dart';

/// App Store and Google Play subscriptions through RevenueCat.
class StoreShop extends Shop {
  StoreShop._(this.available);

  static const _entitlement = 'premium';

  static Future<StoreShop> start() async {
    final key = defaultTargetPlatform == TargetPlatform.iOS ? Config.revenueCatIos : Config.revenueCatAndroid;
    if (key.isEmpty) return StoreShop._(false);
    final shop = StoreShop._(true);
    try {
      await Purchases.configure(PurchasesConfiguration(key));
      Purchases.addCustomerInfoUpdateListener(shop._update);
      shop._update(await Purchases.getCustomerInfo());
    } catch (e) {
      debugPrint('shop not ready: ${e.runtimeType}');
    }
    return shop;
  }

  @override
  final bool available;
  @override
  bool premium = false;
  List<Package> _packages = const [];

  void _update(CustomerInfo info) {
    final now = info.entitlements.active.containsKey(_entitlement);
    if (now == premium) return;
    premium = now;
    notifyListeners();
  }

  @override
  Future<List<Offer>> offers() => _guard(() async {
        final o = (await Purchases.getOfferings()).current;
        _packages = [if (o?.annual != null) o!.annual!, if (o?.monthly != null) o!.monthly!];
        return [
          for (final p in _packages)
            (id: p.identifier, title: p.packageType == PackageType.annual ? 'Yıllık' : 'Aylık', price: p.storeProduct.priceString, period: p.packageType == PackageType.annual ? 'yıl' : 'ay')
        ];
      });

  @override
  Future<bool> buy(String offerId, String? userId) => _guard(() async {
        if (userId != null) await Purchases.logIn(userId);
        await Purchases.purchase(PurchaseParams.package(_packages.firstWhere((p) => p.identifier == offerId)));
        _update(await Purchases.getCustomerInfo());
        return premium;
      });

  @override
  Future<bool> restore(String? userId) => _guard(() async {
        if (userId != null) await Purchases.logIn(userId);
        _update(await Purchases.restorePurchases());
        return premium;
      });

  Future<T> _guard<T>(Future<T> Function() body) async {
    if (!available) throw const AppError('Satın alma henüz açık değil.');
    try {
      return await body();
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) return false as T;
      throw AppError(code == PurchasesErrorCode.paymentPendingError ? 'Ödemen onay bekliyor. Onaylanınca Premium kendiliğinden açılır.' : 'Mağazaya ulaşılamadı. Biraz sonra tekrar dene.');
    }
  }
}
