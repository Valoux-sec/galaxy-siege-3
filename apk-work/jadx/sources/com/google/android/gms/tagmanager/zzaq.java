package com.google.android.gms.tagmanager;

import android.text.TextUtils;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
class zzaq {
    private final long zzSL;
    private final long zzbiX;
    private final long zzbiY;
    private String zzbiZ;

    zzaq(long j, long j2, long j3) {
        this.zzbiX = j;
        this.zzSL = j2;
        this.zzbiY = j3;
    }

    long zzGD() {
        return this.zzbiX;
    }

    long zzGE() {
        return this.zzbiY;
    }

    String zzGF() {
        return this.zzbiZ;
    }

    void zzgf(String str) {
        if (str == null || TextUtils.isEmpty(str.trim())) {
            return;
        }
        this.zzbiZ = str;
    }
}
