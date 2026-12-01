package com.google.android.gms.nearby.messages.devices;

import com.google.android.gms.common.internal.zzw;
import com.google.android.gms.common.internal.zzx;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class zzb {
    private final zzc zzbbZ;

    public zzb(byte[] bArr) {
        this.zzbbZ = new zzc(zzu(bArr));
    }

    private static byte[] zzu(byte[] bArr) {
        zzx.zzb(bArr.length == 16, "Bytes must be a namespace plus instance (16 bytes).");
        return bArr;
    }

    public boolean equals(Object o) {
        if (this == o) {
            return true;
        }
        if (o instanceof zzb) {
            return zzw.equal(this.zzbbZ, ((zzb) o).zzbbZ);
        }
        return false;
    }

    public int hashCode() {
        return zzw.hashCode(this.zzbbZ);
    }

    public String toString() {
        return "EddystoneUid{id=" + zzEt() + '}';
    }

    public String zzEt() {
        return this.zzbbZ.zzEt();
    }
}
