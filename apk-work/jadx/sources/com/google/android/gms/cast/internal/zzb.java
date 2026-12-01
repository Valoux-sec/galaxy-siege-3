package com.google.android.gms.cast.internal;

import com.google.android.gms.common.api.GoogleApiClient;
import com.google.android.gms.common.api.Result;
import com.google.android.gms.common.api.Status;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public abstract class zzb<R extends Result> extends com.google.android.gms.common.api.internal.zza.AbstractC0037zza<R, zze> {
    public zzb(GoogleApiClient googleApiClient) {
        super(zzk.zzUI, googleApiClient);
    }

    public void zzbj(int i) {
        zza(zzc(new Status(i)));
    }

    public void zze(int i, String str) {
        zza(zzc(new Status(i, str, null)));
    }
}
