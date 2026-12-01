package com.google.android.gms.internal;

import android.text.TextUtils;
import com.google.android.gms.plus.PlusShare;
import java.util.HashMap;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class zzpv extends com.google.android.gms.measurement.zze<zzpv> {
    public boolean zzaUP;
    public String zzaxl;

    public String getDescription() {
        return this.zzaxl;
    }

    public void setDescription(String description) {
        this.zzaxl = description;
    }

    public String toString() {
        HashMap map = new HashMap();
        map.put(PlusShare.KEY_CONTENT_DEEP_LINK_METADATA_DESCRIPTION, this.zzaxl);
        map.put("fatal", Boolean.valueOf(this.zzaUP));
        return zzF(map);
    }

    public boolean zzBa() {
        return this.zzaUP;
    }

    @Override // com.google.android.gms.measurement.zze
    public void zza(zzpv zzpvVar) {
        if (!TextUtils.isEmpty(this.zzaxl)) {
            zzpvVar.setDescription(this.zzaxl);
        }
        if (this.zzaUP) {
            zzpvVar.zzao(this.zzaUP);
        }
    }

    public void zzao(boolean z) {
        this.zzaUP = z;
    }
}
