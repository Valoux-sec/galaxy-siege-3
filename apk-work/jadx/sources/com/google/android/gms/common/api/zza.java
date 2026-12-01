package com.google.android.gms.common.api;

import android.app.Activity;
import java.util.Map;
import java.util.WeakHashMap;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public abstract class zza {
    private static final Map<Activity, zza> zzagA = new WeakHashMap();
    private static final Object zzqy = new Object();

    public abstract void remove(int i);
}
