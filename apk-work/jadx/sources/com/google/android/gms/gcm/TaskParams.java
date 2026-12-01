package com.google.android.gms.gcm;

import android.os.Bundle;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class TaskParams {
    private final Bundle extras;
    private final String tag;

    public TaskParams(String tag) {
        this(tag, null);
    }

    public TaskParams(String tag, Bundle extras) {
        this.tag = tag;
        this.extras = extras;
    }

    public Bundle getExtras() {
        return this.extras;
    }

    public String getTag() {
        return this.tag;
    }
}
