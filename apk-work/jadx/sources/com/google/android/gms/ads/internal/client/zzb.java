package com.google.android.gms.ads.internal.client;

import com.google.android.gms.internal.zzhb;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public final class zzb extends zzp.zza {
    private final zza zztz;

    public zzb(zza zzaVar) {
        this.zztz = zzaVar;
    }

    @Override // com.google.android.gms.ads.internal.client.zzp
    public void onAdClicked() {
        this.zztz.onAdClicked();
    }
}
