package com.google.android.gms.internal;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public interface zzji<T> {

    public interface zza {
        void run();
    }

    public static class zzb implements zza {
        @Override // com.google.android.gms.internal.zzji.zza
        public void run() {
        }
    }

    public interface zzc<T> {
        void zze(T t);
    }

    void zza(zzc<T> zzcVar, zza zzaVar);

    void zzh(T t);
}
