package com.google.android.gms.internal;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class zzr extends Exception {
    private long zzC;
    public final zzi zzaj;

    public zzr() {
        this.zzaj = null;
    }

    public zzr(zzi zziVar) {
        this.zzaj = zziVar;
    }

    public zzr(Throwable th) {
        super(th);
        this.zzaj = null;
    }

    void zza(long j) {
        this.zzC = j;
    }
}
