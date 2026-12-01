package com.google.android.gms.nearby.messages.internal;

import android.os.Parcel;
import com.google.android.gms.common.internal.safeparcel.SafeParcelable;
import com.google.android.gms.common.internal.zzw;
import com.google.android.gms.common.internal.zzx;
import com.google.android.gms.nearby.messages.Message;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class MessageWrapper implements SafeParcelable {
    public static final zzl CREATOR = new zzl();
    final int mVersionCode;
    public final Message zzbcu;

    MessageWrapper(int versionCode, Message message) {
        this.mVersionCode = versionCode;
        this.zzbcu = (Message) zzx.zzz(message);
    }

    public static final MessageWrapper zzb(Message message) {
        return new MessageWrapper(1, message);
    }

    @Override // android.os.Parcelable
    public int describeContents() {
        zzl zzlVar = CREATOR;
        return 0;
    }

    public boolean equals(Object o) {
        if (this == o) {
            return true;
        }
        if (o instanceof MessageWrapper) {
            return zzw.equal(this.zzbcu, ((MessageWrapper) o).zzbcu);
        }
        return false;
    }

    public int hashCode() {
        return zzw.hashCode(this.zzbcu);
    }

    @Override // android.os.Parcelable
    public void writeToParcel(Parcel out, int flags) {
        zzl zzlVar = CREATOR;
        zzl.zza(this, out, flags);
    }
}
