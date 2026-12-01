package com.google.android.gms.internal;

import android.util.Log;
import com.google.ads.AdRequest;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public final class zzin extends com.google.android.gms.ads.internal.util.client.zzb {
    public static void v(String msg) {
        if (zzhp()) {
            Log.v(AdRequest.LOGTAG, msg);
        }
    }

    public static boolean zzho() {
        return zzbt.zzwK.get().booleanValue();
    }

    private static boolean zzhp() {
        return zzQ(2) && zzho();
    }
}
