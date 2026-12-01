package com.google.android.gms.internal;

import com.google.android.gms.ads.formats.NativeContentAd;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public class zzcx extends zzcs.zza {
    private final NativeContentAd.OnContentAdLoadedListener zzyT;

    public zzcx(NativeContentAd.OnContentAdLoadedListener onContentAdLoadedListener) {
        this.zzyT = onContentAdLoadedListener;
    }

    @Override // com.google.android.gms.internal.zzcs
    public void zza(zzcn zzcnVar) {
        this.zzyT.onContentAdLoaded(zzb(zzcnVar));
    }

    zzco zzb(zzcn zzcnVar) {
        return new zzco(zzcnVar);
    }
}
