package com.google.android.gms.drive.internal;

import android.os.Parcel;
import android.os.Parcelable;
import com.google.android.gms.common.internal.safeparcel.SafeParcelable;
import com.google.android.gms.drive.DriveId;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class ControlProgressRequest implements SafeParcelable {
    public static final Parcelable.Creator<ControlProgressRequest> CREATOR = new zzj();
    final int mVersionCode;
    final DriveId zzaoz;
    final int zzaqq;
    final int zzaqr;
    final ParcelableTransferPreferences zzaqs;

    ControlProgressRequest(int versionCode, int controllerType, int methodCode, DriveId driveId, ParcelableTransferPreferences transferPreferences) {
        this.mVersionCode = versionCode;
        this.zzaqq = controllerType;
        this.zzaqr = methodCode;
        this.zzaoz = driveId;
        this.zzaqs = transferPreferences;
    }

    @Override // android.os.Parcelable
    public int describeContents() {
        return 0;
    }

    @Override // android.os.Parcelable
    public void writeToParcel(Parcel dest, int flags) {
        zzj.zza(this, dest, flags);
    }
}
