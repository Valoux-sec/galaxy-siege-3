package com.google.android.gms.drive;

import android.os.Parcel;
import android.os.Parcelable;
import com.google.android.gms.common.internal.safeparcel.SafeParcelable;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class DriveFileRange implements SafeParcelable {
    public static final Parcelable.Creator<DriveFileRange> CREATOR = new zzc();
    final int mVersionCode;
    final long zzaoJ;
    final long zzaoK;

    DriveFileRange(int versionCode, long fromByte, long toByte) {
        this.mVersionCode = versionCode;
        this.zzaoJ = fromByte;
        this.zzaoK = toByte;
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
