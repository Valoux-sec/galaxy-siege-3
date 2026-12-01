package com.google.android.gms.internal;

import android.text.TextUtils;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public final class zzbm {
    private String zzvq;

    public zzbm() {
        this(zzbt.zzvB.zzdq());
    }

    public zzbm(String str) {
        this.zzvq = TextUtils.isEmpty(str) ? zzbt.zzvB.zzdq() : str;
    }

    public String zzdp() {
        return this.zzvq;
    }
}
