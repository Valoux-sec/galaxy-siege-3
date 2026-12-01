package com.google.android.gms.measurement;

import com.google.android.gms.common.internal.zzx;
import com.google.android.gms.internal.zzmq;
import com.google.android.gms.measurement.zzf;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public abstract class zzf<T extends zzf> {
    private final zzg zzaUs;
    protected final zzc zzaUt;
    private final List<zzd> zzaUu;

    protected zzf(zzg zzgVar, zzmq zzmqVar) {
        zzx.zzz(zzgVar);
        this.zzaUs = zzgVar;
        this.zzaUu = new ArrayList();
        zzc zzcVar = new zzc(this, zzmqVar);
        zzcVar.zzAE();
        this.zzaUt = zzcVar;
    }

    protected zzg zzAC() {
        return this.zzaUs;
    }

    public zzc zzAF() {
        return this.zzaUt;
    }

    public List<zzi> zzAG() {
        return this.zzaUt.zzAw();
    }

    protected void zza(zzc zzcVar) {
    }

    protected void zzd(zzc zzcVar) {
        Iterator<zzd> it = this.zzaUu.iterator();
        while (it.hasNext()) {
            it.next().zza(this, zzcVar);
        }
    }

    public zzc zziy() {
        zzc zzcVarZzAu = this.zzaUt.zzAu();
        zzd(zzcVarZzAu);
        return zzcVarZzAu;
    }
}
