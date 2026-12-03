import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ads.dart';

/// One-time non-consumable. Never unlock from an unverified stream event.
/// Explicit release configuration prevents charging for an unconfigured SKU.
class AdPurchaseService extends GetxService {
  AdPurchaseService(this.prefs,this.ads);
  final SharedPreferences prefs;
  final AdService ads;
  static const productId='zzan_remove_ads';
  static const enabled=bool.fromEnvironment('ZZAN_IAP_ENABLED');
  static const googleKey=String.fromEnvironment('ZZAN_GOOGLE_PLAY_PUBLIC_KEY');
  static bool get configured=>enabled&&(Platform.isIOS||Platform.isAndroid&&googleKey.isNotEmpty);
  static const _native=MethodChannel('com.zzan/purchase');
  final product=Rxn<ProductDetails>();
  final busy=false.obs;
  final status=''.obs;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  Future<void> _queue=Future.value();
  bool _initialized=false;
  Future<void> initialize() async{
    if(!configured||_initialized)return;
    _initialized=true;
    final store=InAppPurchase.instance;
    _subscription=store.purchaseStream.listen((items){
      _queue=_queue.then((_)=>_process(items)).catchError((Object _){busy.value=false;status.value='error';});
    },onError:(Object _){busy.value=false;status.value='error';});
    await refresh();
  }
  Future<void> refresh() async{
    if(!configured||busy.value)return;
    busy.value=true;status.value='';
    try{
      if(!await InAppPurchase.instance.isAvailable()){status.value='unavailable';return;}
      final response=await InAppPurchase.instance.queryProductDetails({productId});
      product.value=response.productDetails.firstWhereOrNull((p)=>p.id==productId);
      if(product.value==null){status.value='unavailable';}
      await _syncOwnership();
    }catch(_){status.value='error';}finally{busy.value=false;}
  }
  Future<void> buy() async{
    final item=product.value;
    if(!configured||busy.value||ads.removed.value||item==null)return;
    busy.value=true;status.value='';
    try{
      final launched=await InAppPurchase.instance.buyNonConsumable(purchaseParam:PurchaseParam(productDetails:item));
      if(!launched){busy.value=false;status.value='error';}
    }catch(_){busy.value=false;status.value='error';}
  }
  Future<void> restore() async{
    if(!configured||busy.value)return;
    busy.value=true;status.value='';
    try{
      await InAppPurchase.instance.restorePurchases();
      await _syncOwnership();
      // Purchase stream performs verification and grants; never infer ownership
      // simply from restorePurchases() returning normally.
      if(status.value.isEmpty)status.value='restoreRequested';
    }catch(_){status.value='error';}finally{busy.value=false;}
  }
  Future<void> _syncOwnership() async{
    if(Platform.isIOS){
      final verified=await _native.invokeMethod<bool>('verifyEntitlement',productId);
      if(verified!=null&&verified!=ads.removed.value)await _grant(verified);
    }else if(Platform.isAndroid){
      final addition=InAppPurchase.instance.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final response=await addition.queryPastPurchases();
      if(response.error!=null)return; // keep last verified result if store is unavailable
      final matching=response.pastPurchases.where((p)=>p.productID==productId).toList();
      var owned=false;
      for(final p in matching){if((p.status==PurchaseStatus.purchased||p.status==PurchaseStatus.restored)&&await _verify(p)){owned=true;}}
      if(owned!=ads.removed.value)await _grant(owned);
    }
  }
  Future<bool> _verify(PurchaseDetails p)async{
    if(p.productID!=productId)return false;
    if(Platform.isIOS)return await _native.invokeMethod<bool>('verifyEntitlement',productId)==true;
    if(Platform.isAndroid&&googleKey.isNotEmpty&&p is GooglePlayPurchaseDetails){
      return await _native.invokeMethod<bool>('verifyGooglePurchase',{
        'data':p.billingClientPurchase.originalJson,
        'signature':p.billingClientPurchase.signature,'key':googleKey})==true;
    }
    return false;
  }
  Future<void> _grant(bool value) async{
    await prefs.setBool('verifiedAdRemoval',value);
    await ads.setRemoved(value);
  }
  Future<void> _process(List<PurchaseDetails> items)async{
    for(final p in items){
      if(p.productID!=productId)continue;
      if(p.status==PurchaseStatus.pending){status.value='pending';busy.value=true;continue;}
      try{
        if(p.status==PurchaseStatus.purchased||p.status==PurchaseStatus.restored){
          if(await _verify(p)){
            await _grant(true);
            if(p.pendingCompletePurchase)await InAppPurchase.instance.completePurchase(p);
            status.value='owned';
          }else{status.value='verificationFailed';}
        }else if(p.status==PurchaseStatus.canceled){status.value='cancelled';}
        else if(p.status==PurchaseStatus.error){status.value='error';}
      }catch(_){status.value='error';}finally{busy.value=false;}
    }
  }
  @override void onClose(){_subscription?.cancel();super.onClose();}
}
