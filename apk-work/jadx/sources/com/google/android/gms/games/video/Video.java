package com.google.android.gms.games.video;

import android.os.Parcelable;
import com.google.android.gms.common.data.Freezable;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public interface Video extends Parcelable, Freezable<Video> {
    int getDuration();

    long getFileSize();

    String getPackageName();

    long getStartTime();

    String zzxX();
}
