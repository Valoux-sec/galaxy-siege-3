package com.google.android.gms.ads.internal.request;

import com.google.android.gms.internal.zzhb;
import java.lang.ref.WeakReference;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public final class zzg extends zzk.zza {
    private final WeakReference<zzc.zza> zzHR;

    public zzg(zzc.zza zzaVar) {
        this.zzHR = new WeakReference<>(zzaVar);
    }

    @Override // com.google.android.gms.ads.internal.request.zzk
    public void zzb(AdResponseParcel adResponseParcel) {
        zzc.zza zzaVar = this.zzHR.get();
        if (zzaVar != null) {
            zzaVar.zzb(adResponseParcel);
        }
    }
}
