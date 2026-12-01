package com.google.android.gms.tagmanager;

import java.util.Map;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
class zzan extends zzbv {
    private static final String ID = com.google.android.gms.internal.zzad.GREATER_THAN.toString();

    public zzan() {
        super(ID);
    }

    @Override // com.google.android.gms.tagmanager.zzbv
    protected boolean zza(zzde zzdeVar, zzde zzdeVar2, Map<String, com.google.android.gms.internal.zzag.zza> map) {
        return zzdeVar.compareTo(zzdeVar2) > 0;
    }
}
