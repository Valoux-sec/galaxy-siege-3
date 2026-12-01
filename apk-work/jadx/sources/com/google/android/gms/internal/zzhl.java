package com.google.android.gms.internal;

import android.content.Context;
import com.google.android.gms.ads.internal.util.client.VersionInfoParcel;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public abstract class zzhl {
    public abstract void zza(Context context, zzhf zzhfVar, VersionInfoParcel versionInfoParcel);

    protected void zze(zzhf zzhfVar) {
        zzhfVar.zzgD();
        if (zzhfVar.zzgB() != null) {
            zzhfVar.zzgB().release();
        }
    }
}
