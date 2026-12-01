package com.google.android.gms.drive;

import android.os.Parcel;
import android.os.Parcelable;
import com.google.android.gms.common.internal.zzx;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public abstract class WriteAwareParcelable implements Parcelable {
    private volatile transient boolean zzapw = false;

    @Override // android.os.Parcelable
    public void writeToParcel(Parcel dest, int flags) {
        zzx.zzab(!zzsT());
        this.zzapw = true;
        zzJ(dest, flags);
    }

    protected abstract void zzJ(Parcel parcel, int i);

    public final boolean zzsT() {
        return this.zzapw;
    }
}
