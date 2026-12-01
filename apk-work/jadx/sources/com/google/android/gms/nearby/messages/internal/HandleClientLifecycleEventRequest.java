package com.google.android.gms.nearby.messages.internal;

import android.os.Parcel;
import android.os.Parcelable;
import com.google.android.gms.common.internal.safeparcel.SafeParcelable;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class HandleClientLifecycleEventRequest implements SafeParcelable {
    public static final Parcelable.Creator<HandleClientLifecycleEventRequest> CREATOR = new zzc();
    public final int versionCode;
    public final ClientAppContext zzbcs;
    public final int zzbct;

    HandleClientLifecycleEventRequest(int versionCode, ClientAppContext clientAppContext, int clientLifecycleEvent) {
        this.versionCode = versionCode;
        this.zzbcs = clientAppContext;
        this.zzbct = clientLifecycleEvent;
    }

    public HandleClientLifecycleEventRequest(ClientAppContext clientAppContext, int clientLifecycleEvent) {
        this(1, clientAppContext, clientLifecycleEvent);
    }

    @Override // android.os.Parcelable
    public int describeContents() {
        return 0;
    }

    @Override // android.os.Parcelable
    public void writeToParcel(Parcel dest, int flags) {
        zzc.zza(this, dest, flags);
    }
}
