package com.google.android.gms.internal;

import java.util.regex.Pattern;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class zzni {
    private static final Pattern zzaok = Pattern.compile("\\$\\{(.*?)\\}");

    public static boolean zzcV(String str) {
        return str == null || com.google.android.gms.common.internal.zze.zzakF.zzb(str);
    }
}
