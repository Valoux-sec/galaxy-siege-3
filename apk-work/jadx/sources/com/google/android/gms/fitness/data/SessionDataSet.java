package com.google.android.gms.fitness.data;

import android.os.Parcel;
import android.os.Parcelable;
import com.google.android.gms.common.internal.safeparcel.SafeParcelable;
import com.google.android.gms.common.internal.zzw;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class SessionDataSet implements SafeParcelable {
    public static final Parcelable.Creator<SessionDataSet> CREATOR = new zzr();
    final int mVersionCode;
    private final Session zzavX;
    private final DataSet zzaxn;

    SessionDataSet(int versionCode, Session session, DataSet dataSet) {
        this.mVersionCode = versionCode;
        this.zzavX = session;
        this.zzaxn = dataSet;
    }

    private boolean zza(SessionDataSet sessionDataSet) {
        return zzw.equal(this.zzavX, sessionDataSet.zzavX) && zzw.equal(this.zzaxn, sessionDataSet.zzaxn);
    }

    @Override // android.os.Parcelable
    public int describeContents() {
        return 0;
    }

    public boolean equals(Object o) {
        return o == this || ((o instanceof SessionDataSet) && zza((SessionDataSet) o));
    }

    public DataSet getDataSet() {
        return this.zzaxn;
    }

    public Session getSession() {
        return this.zzavX;
    }

    public int hashCode() {
        return zzw.hashCode(this.zzavX, this.zzaxn);
    }

    public String toString() {
        return zzw.zzy(this).zzg("session", this.zzavX).zzg("dataSet", this.zzaxn).toString();
    }

    @Override // android.os.Parcelable
    public void writeToParcel(Parcel dest, int flags) {
        zzr.zza(this, dest, flags);
    }
}
