package com.google.android.gms.auth.api.credentials.internal;

import android.content.Context;
import android.os.RemoteException;
import com.google.android.gms.auth.api.Auth;
import com.google.android.gms.common.api.GoogleApiClient;
import com.google.android.gms.common.api.Result;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
abstract class zze<R extends Result> extends com.google.android.gms.common.api.internal.zza.AbstractC0037zza<R, zzf> {
    zze(GoogleApiClient googleApiClient) {
        super(Auth.zzVu, googleApiClient);
    }

    protected abstract void zza(Context context, zzj zzjVar) throws RemoteException;

    /* JADX INFO: Access modifiers changed from: protected */
    @Override // com.google.android.gms.common.api.internal.zza.AbstractC0037zza
    public final void zza(zzf zzfVar) throws RemoteException {
        zza(zzfVar.getContext(), zzfVar.zzqJ());
    }
}
