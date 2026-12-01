package com.google.android.gms.internal;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public class zzhr extends com.google.android.gms.ads.internal.reward.client.zza.AbstractBinderC0019zza {
    private final String zzJN;
    private final int zzKt;

    public zzhr(String str, int i) {
        this.zzJN = str;
        this.zzKt = i;
    }

    @Override // com.google.android.gms.ads.internal.reward.client.zza
    public int getAmount() {
        return this.zzKt;
    }

    @Override // com.google.android.gms.ads.internal.reward.client.zza
    public String getType() {
        return this.zzJN;
    }
}
