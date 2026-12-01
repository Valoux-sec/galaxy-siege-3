package com.google.android.gms.location.places.personalized;

import android.os.Parcel;
import android.os.Parcelable;
import com.google.android.gms.common.api.Result;
import com.google.android.gms.common.api.Status;
import com.google.android.gms.common.internal.safeparcel.SafeParcelable;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class PlaceAliasResult implements Result, SafeParcelable {
    public static final Parcelable.Creator<PlaceAliasResult> CREATOR = new zzc();
    final int mVersionCode;
    private final Status zzUX;
    final PlaceUserData zzaRf;

    PlaceAliasResult(int versionCode, Status status, PlaceUserData placeUserData) {
        this.mVersionCode = versionCode;
        this.zzUX = status;
        this.zzaRf = placeUserData;
    }

    @Override // android.os.Parcelable
    public int describeContents() {
        return 0;
    }

    @Override // com.google.android.gms.common.api.Result
    public Status getStatus() {
        return this.zzUX;
    }

    @Override // android.os.Parcelable
    public void writeToParcel(Parcel parcel, int flags) {
        zzc.zza(this, parcel, flags);
    }

    public PlaceUserData zzzC() {
        return this.zzaRf;
    }
}
