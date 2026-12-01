package com.google.android.gms.internal;

import java.util.Iterator;
import java.util.LinkedList;
import java.util.List;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public class zzdq implements Iterable<zzdp> {
    private final List<zzdp> zzzM = new LinkedList();

    private zzdp zzf(zzjp zzjpVar) {
        for (zzdp zzdpVar : com.google.android.gms.ads.internal.zzr.zzbR()) {
            if (zzdpVar.zzpD == zzjpVar) {
                return zzdpVar;
            }
        }
        return null;
    }

    @Override // java.lang.Iterable
    public Iterator<zzdp> iterator() {
        return this.zzzM.iterator();
    }

    public void zza(zzdp zzdpVar) {
        this.zzzM.add(zzdpVar);
    }

    public void zzb(zzdp zzdpVar) {
        this.zzzM.remove(zzdpVar);
    }

    public boolean zzd(zzjp zzjpVar) {
        zzdp zzdpVarZzf = zzf(zzjpVar);
        if (zzdpVarZzf == null) {
            return false;
        }
        zzdpVarZzf.zzzJ.abort();
        return true;
    }

    public boolean zze(zzjp zzjpVar) {
        return zzf(zzjpVar) != null;
    }
}
