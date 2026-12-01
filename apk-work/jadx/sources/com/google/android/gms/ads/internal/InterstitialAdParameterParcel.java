package com.google.android.gms.ads.internal;

import android.os.Parcel;
import com.google.android.gms.common.internal.safeparcel.SafeParcelable;
import com.google.android.gms.internal.zzhb;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public final class InterstitialAdParameterParcel implements SafeParcelable {
    public static final zzl CREATOR = new zzl();
    public final int versionCode;
    public final boolean zzql;
    public final boolean zzqm;
    public final String zzqn;
    public final boolean zzqo;
    public final float zzqp;

    InterstitialAdParameterParcel(int versionCode, boolean transparentBackground, boolean hideStatusBar, String backgroundImage, boolean blur, float blurRadius) {
        this.versionCode = versionCode;
        this.zzql = transparentBackground;
        this.zzqm = hideStatusBar;
        this.zzqn = backgroundImage;
        this.zzqo = blur;
        this.zzqp = blurRadius;
    }

    public InterstitialAdParameterParcel(boolean transparentBackground, boolean hideStatusBar, String backgroundImage, boolean blur, float blurRadius) {
        this(2, transparentBackground, hideStatusBar, backgroundImage, blur, blurRadius);
    }

    @Override // android.os.Parcelable
    public int describeContents() {
        return 0;
    }

    @Override // android.os.Parcelable
    public void writeToParcel(Parcel out, int flags) {
        zzl.zza(this, out, flags);
    }
}
