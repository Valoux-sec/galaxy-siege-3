package com.google.android.gms.internal;

import com.google.android.gms.common.api.Status;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class zzph extends zzow.zza {
    private final com.google.android.gms.common.api.internal.zza.zzb<Status> zzamC;

    public zzph(com.google.android.gms.common.api.internal.zza.zzb<Status> zzbVar) {
        this.zzamC = zzbVar;
    }

    @Override // com.google.android.gms.internal.zzow
    public void zzp(Status status) {
        this.zzamC.zzs(status);
    }
}
