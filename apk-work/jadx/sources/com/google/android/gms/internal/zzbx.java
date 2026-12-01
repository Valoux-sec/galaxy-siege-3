package com.google.android.gms.internal;

import android.support.annotation.Nullable;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public class zzbx {
    @Nullable
    public static zzbz zza(@Nullable zzcb zzcbVar, long j) {
        if (zzcbVar == null) {
            return null;
        }
        return zzcbVar.zzb(j);
    }

    public static boolean zza(@Nullable zzcb zzcbVar, @Nullable zzbz zzbzVar, long j, String... strArr) {
        if (zzcbVar == null || zzbzVar == null) {
            return false;
        }
        return zzcbVar.zza(zzbzVar, j, strArr);
    }

    public static boolean zza(@Nullable zzcb zzcbVar, @Nullable zzbz zzbzVar, String... strArr) {
        if (zzcbVar == null || zzbzVar == null) {
            return false;
        }
        return zzcbVar.zza(zzbzVar, strArr);
    }

    @Nullable
    public static zzbz zzb(@Nullable zzcb zzcbVar) {
        if (zzcbVar == null) {
            return null;
        }
        return zzcbVar.zzdB();
    }
}
