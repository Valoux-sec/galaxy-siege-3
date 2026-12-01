package com.google.android.gms.internal;

import android.content.Context;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class zzrt {
    public static final Integer zzbmw = 0;
    public static final Integer zzbmx = 1;
    private final Context mContext;
    private final ExecutorService zzbkn;

    public zzrt(Context context) {
        this(context, Executors.newSingleThreadExecutor());
    }

    zzrt(Context context, ExecutorService executorService) {
        this.mContext = context;
        this.zzbkn = executorService;
    }
}
