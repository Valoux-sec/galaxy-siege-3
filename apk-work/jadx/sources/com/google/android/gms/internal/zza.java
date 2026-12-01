package com.google.android.gms.internal;

import android.content.Intent;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class zza extends zzr {
    private Intent zza;

    public zza() {
    }

    public zza(zzi zziVar) {
        super(zziVar);
    }

    @Override // java.lang.Throwable
    public String getMessage() {
        return this.zza != null ? "User needs to (re)enter credentials." : super.getMessage();
    }
}
