package com.google.android.gms.ads.internal.util.client;

import android.util.Log;
import com.google.ads.AdRequest;
import com.google.android.gms.internal.zzhb;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public class zzb {
    public static void e(String msg) {
        if (zzQ(6)) {
            Log.e(AdRequest.LOGTAG, msg);
        }
    }

    public static boolean zzQ(int i) {
        return i >= 5 || Log.isLoggable(AdRequest.LOGTAG, i);
    }

    public static void zza(String str, Throwable th) {
        if (zzQ(3)) {
            Log.d(AdRequest.LOGTAG, str, th);
        }
    }

    public static void zzaI(String str) {
        if (zzQ(3)) {
            Log.d(AdRequest.LOGTAG, str);
        }
    }

    public static void zzaJ(String str) {
        if (zzQ(4)) {
            Log.i(AdRequest.LOGTAG, str);
        }
    }

    public static void zzaK(String str) {
        if (zzQ(5)) {
            Log.w(AdRequest.LOGTAG, str);
        }
    }

    public static void zzb(String str, Throwable th) {
        if (zzQ(6)) {
            Log.e(AdRequest.LOGTAG, str, th);
        }
    }

    public static void zzc(String str, Throwable th) {
        if (zzQ(4)) {
            Log.i(AdRequest.LOGTAG, str, th);
        }
    }

    public static void zzd(String str, Throwable th) {
        if (zzQ(5)) {
            Log.w(AdRequest.LOGTAG, str, th);
        }
    }
}
