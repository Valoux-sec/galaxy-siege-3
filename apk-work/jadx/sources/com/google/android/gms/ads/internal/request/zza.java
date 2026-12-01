package com.google.android.gms.ads.internal.request;

import android.content.Context;
import com.google.android.gms.internal.zzan;
import com.google.android.gms.internal.zzhb;
import com.google.android.gms.internal.zzif;
import com.google.android.gms.internal.zzim;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public class zza {

    /* JADX INFO: renamed from: com.google.android.gms.ads.internal.request.zza$zza, reason: collision with other inner class name */
    public interface InterfaceC0015zza {
        void zza(zzif.zza zzaVar);
    }

    public zzim zza(Context context, AdRequestInfoParcel.zza zzaVar, zzan zzanVar, InterfaceC0015zza interfaceC0015zza) {
        zzim zzmVar = zzaVar.zzHt.extras.getBundle("sdk_less_server_data") != null ? new zzm(context, zzaVar, interfaceC0015zza) : new zzb(context, zzaVar, zzanVar, interfaceC0015zza);
        zzmVar.zzgd();
        return zzmVar;
    }
}
