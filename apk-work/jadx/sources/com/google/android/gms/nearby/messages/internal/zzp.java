package com.google.android.gms.nearby.messages.internal;

import android.os.RemoteException;
import com.google.android.gms.common.api.Status;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class zzp extends zze.zza {
    private final com.google.android.gms.common.api.internal.zza.zzb<Status> zzbcS;

    private zzp(com.google.android.gms.common.api.internal.zza.zzb<Status> zzbVar) {
        this.zzbcS = zzbVar;
    }

    static zzp zzn(com.google.android.gms.common.api.internal.zza.zzb<Status> zzbVar) {
        return new zzp(zzbVar);
    }

    @Override // com.google.android.gms.nearby.messages.internal.zze
    public void zzbb(Status status) throws RemoteException {
        this.zzbcS.zzs(status);
    }
}
