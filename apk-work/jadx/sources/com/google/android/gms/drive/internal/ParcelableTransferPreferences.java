package com.google.android.gms.drive.internal;

import android.os.Parcel;
import android.os.Parcelable;
import com.google.android.gms.common.internal.safeparcel.SafeParcelable;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class ParcelableTransferPreferences implements SafeParcelable {
    public static final Parcelable.Creator<ParcelableTransferPreferences> CREATOR = new zzbn();
    final int mVersionCode;
    final int zzarG;
    final int zzarH;
    final boolean zzasA;

    ParcelableTransferPreferences(int versionCode, int networkTypePreference, int batteryUsagePreference, boolean isRoamingAllowed) {
        this.mVersionCode = versionCode;
        this.zzarG = networkTypePreference;
        this.zzarH = batteryUsagePreference;
        this.zzasA = isRoamingAllowed;
    }

    @Override // android.os.Parcelable
    public int describeContents() {
        return 0;
    }

    @Override // android.os.Parcelable
    public void writeToParcel(Parcel dest, int flags) {
        zzbn.zza(this, dest, flags);
    }
}
