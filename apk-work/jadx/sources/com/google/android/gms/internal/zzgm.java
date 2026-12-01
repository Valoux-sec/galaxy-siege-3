package com.google.android.gms.internal;

import com.google.android.gms.ads.purchase.PlayStorePurchaseListener;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public final class zzgm extends zzgh.zza {
    private final PlayStorePurchaseListener zzuP;

    public zzgm(PlayStorePurchaseListener playStorePurchaseListener) {
        this.zzuP = playStorePurchaseListener;
    }

    @Override // com.google.android.gms.internal.zzgh
    public boolean isValidPurchase(String productId) {
        return this.zzuP.isValidPurchase(productId);
    }

    @Override // com.google.android.gms.internal.zzgh
    public void zza(zzgg zzggVar) {
        this.zzuP.onInAppPurchaseFinished(new zzgk(zzggVar));
    }
}
