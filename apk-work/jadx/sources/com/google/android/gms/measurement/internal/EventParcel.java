package com.google.android.gms.measurement.internal;

import android.os.Parcel;
import com.google.android.gms.common.internal.safeparcel.SafeParcelable;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class EventParcel implements SafeParcelable {
    public static final zzk CREATOR = new zzk();
    public final String name;
    public final int versionCode;
    public final EventParams zzaVV;
    public final String zzaVW;
    public final long zzaVX;

    EventParcel(int versionCode, String name, EventParams params, String origin, long eventTimeInMilliseconds) {
        this.versionCode = versionCode;
        this.name = name;
        this.zzaVV = params;
        this.zzaVW = origin;
        this.zzaVX = eventTimeInMilliseconds;
    }

    public EventParcel(String name, EventParams params, String origin, long eventTimeInMilliseconds) {
        this.versionCode = 1;
        this.name = name;
        this.zzaVV = params;
        this.zzaVW = origin;
        this.zzaVX = eventTimeInMilliseconds;
    }

    @Override // android.os.Parcelable
    public int describeContents() {
        return 0;
    }

    public String toString() {
        return "origin=" + this.zzaVW + ",name=" + this.name + ",params=" + this.zzaVV;
    }

    @Override // android.os.Parcelable
    public void writeToParcel(Parcel out, int flags) {
        zzk.zza(this, out, flags);
    }
}
