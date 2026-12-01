package com.google.android.gms.internal;

import com.google.android.gms.ads.formats.NativeCustomTemplateAd;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public class zzcz extends zzcu.zza {
    private final NativeCustomTemplateAd.OnCustomTemplateAdLoadedListener zzyV;

    public zzcz(NativeCustomTemplateAd.OnCustomTemplateAdLoadedListener onCustomTemplateAdLoadedListener) {
        this.zzyV = onCustomTemplateAdLoadedListener;
    }

    @Override // com.google.android.gms.internal.zzcu
    public void zza(zzcp zzcpVar) {
        this.zzyV.onCustomTemplateAdLoaded(new zzcq(zzcpVar));
    }
}
