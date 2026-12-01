package com.google.android.gms.internal;

import com.google.android.gms.ads.formats.NativeAppInstallAd;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public class zzcw extends zzcr.zza {
    private final NativeAppInstallAd.OnAppInstallAdLoadedListener zzyS;

    public zzcw(NativeAppInstallAd.OnAppInstallAdLoadedListener onAppInstallAdLoadedListener) {
        this.zzyS = onAppInstallAdLoadedListener;
    }

    @Override // com.google.android.gms.internal.zzcr
    public void zza(zzcl zzclVar) {
        this.zzyS.onAppInstallAdLoaded(zzb(zzclVar));
    }

    zzcm zzb(zzcl zzclVar) {
        return new zzcm(zzclVar);
    }
}
