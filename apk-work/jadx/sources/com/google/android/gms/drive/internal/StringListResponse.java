package com.google.android.gms.drive.internal;

import android.os.Parcel;
import android.os.Parcelable;
import com.google.android.gms.common.internal.safeparcel.SafeParcelable;
import java.util.List;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class StringListResponse implements SafeParcelable {
    public static final Parcelable.Creator<StringListResponse> CREATOR = new zzbw();
    private final int mVersionCode;
    private final List<String> zzasD;

    StringListResponse(int versionCode, List<String> strings) {
        this.mVersionCode = versionCode;
        this.zzasD = strings;
    }

    @Override // android.os.Parcelable
    public int describeContents() {
        return 0;
    }

    public int getVersionCode() {
        return this.mVersionCode;
    }

    @Override // android.os.Parcelable
    public void writeToParcel(Parcel dest, int flags) {
        zzbw.zza(this, dest, flags);
    }

    public List<String> zztx() {
        return this.zzasD;
    }
}
