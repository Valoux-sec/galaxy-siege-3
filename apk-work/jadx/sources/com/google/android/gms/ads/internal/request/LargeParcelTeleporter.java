package com.google.android.gms.ads.internal.request;

import android.os.Parcel;
import android.os.ParcelFileDescriptor;
import android.os.Parcelable;
import com.google.android.gms.ads.internal.zzr;
import com.google.android.gms.common.internal.safeparcel.SafeParcelable;
import com.google.android.gms.internal.zzhb;
import com.google.android.gms.internal.zzin;
import com.google.android.gms.internal.zzna;
import java.io.DataOutputStream;
import java.io.IOException;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
public final class LargeParcelTeleporter implements SafeParcelable {
    public static final Parcelable.Creator<LargeParcelTeleporter> CREATOR = new zzl();
    final int mVersionCode;
    ParcelFileDescriptor zzIq;
    private Parcelable zzIr;
    private boolean zzIs;

    LargeParcelTeleporter(int versionCode, ParcelFileDescriptor parcelFileDescriptor) {
        this.mVersionCode = versionCode;
        this.zzIq = parcelFileDescriptor;
        this.zzIr = null;
        this.zzIs = true;
    }

    public LargeParcelTeleporter(SafeParcelable teleportee) {
        this.mVersionCode = 1;
        this.zzIq = null;
        this.zzIr = teleportee;
        this.zzIs = false;
    }

    @Override // android.os.Parcelable
    public int describeContents() {
        return 0;
    }

    @Override // android.os.Parcelable
    public void writeToParcel(Parcel dest, int flags) {
        if (this.zzIq == null) {
            Parcel parcelObtain = Parcel.obtain();
            try {
                this.zzIr.writeToParcel(parcelObtain, 0);
                byte[] bArrMarshall = parcelObtain.marshall();
                parcelObtain.recycle();
                this.zzIq = zzf(bArrMarshall);
            } catch (Throwable th) {
                parcelObtain.recycle();
                throw th;
            }
        }
        zzl.zza(this, dest, flags);
    }

    /* JADX WARN: Bottom block not found for handler: all -> 0x0052 */
    /*
        Code decompiled incorrectly, please refer to instructions dump.
        To view partially-correct add '--show-bad-code' argument
    */
    public <T extends com.google.android.gms.common.internal.safeparcel.SafeParcelable> T zza(android.os.Parcelable.Creator<T> r6) {
        /*
            r5 = this;
            r4 = 0
            boolean r0 = r5.zzIs
            if (r0 == 0) goto L44
            android.os.ParcelFileDescriptor r0 = r5.zzIq
            if (r0 != 0) goto L10
            java.lang.String r0 = "File descriptor is empty, returning null."
            com.google.android.gms.internal.zzin.e(r0)
            r0 = 0
        Lf:
            return r0
        L10:
            java.io.DataInputStream r1 = new java.io.DataInputStream
            android.os.ParcelFileDescriptor$AutoCloseInputStream r0 = new android.os.ParcelFileDescriptor$AutoCloseInputStream
            android.os.ParcelFileDescriptor r2 = r5.zzIq
            r0.<init>(r2)
            r1.<init>(r0)
            int r0 = r1.readInt()     // Catch: java.io.IOException -> L49 java.lang.Throwable -> L52
            byte[] r0 = new byte[r0]     // Catch: java.io.IOException -> L49 java.lang.Throwable -> L52
            r2 = 0
            int r3 = r0.length     // Catch: java.io.IOException -> L49 java.lang.Throwable -> L52
            r1.readFully(r0, r2, r3)     // Catch: java.io.IOException -> L49 java.lang.Throwable -> L52
            com.google.android.gms.internal.zzna.zzb(r1)
            android.os.Parcel r1 = android.os.Parcel.obtain()
            r2 = 0
            int r3 = r0.length     // Catch: java.lang.Throwable -> L57
            r1.unmarshall(r0, r2, r3)     // Catch: java.lang.Throwable -> L57
            r0 = 0
            r1.setDataPosition(r0)     // Catch: java.lang.Throwable -> L57
            java.lang.Object r0 = r6.createFromParcel(r1)     // Catch: java.lang.Throwable -> L57
            com.google.android.gms.common.internal.safeparcel.SafeParcelable r0 = (com.google.android.gms.common.internal.safeparcel.SafeParcelable) r0     // Catch: java.lang.Throwable -> L57
            r5.zzIr = r0     // Catch: java.lang.Throwable -> L57
            r1.recycle()
            r5.zzIs = r4
        L44:
            android.os.Parcelable r0 = r5.zzIr
            com.google.android.gms.common.internal.safeparcel.SafeParcelable r0 = (com.google.android.gms.common.internal.safeparcel.SafeParcelable) r0
            goto Lf
        L49:
            r0 = move-exception
            java.lang.IllegalStateException r2 = new java.lang.IllegalStateException     // Catch: java.lang.Throwable -> L52
            java.lang.String r3 = "Could not read from parcel file descriptor"
            r2.<init>(r3, r0)     // Catch: java.lang.Throwable -> L52
            throw r2     // Catch: java.lang.Throwable -> L52
        L52:
            r0 = move-exception
            com.google.android.gms.internal.zzna.zzb(r1)
            throw r0
        L57:
            r0 = move-exception
            r1.recycle()
            throw r0
        */
        throw new UnsupportedOperationException("Method not decompiled: com.google.android.gms.ads.internal.request.LargeParcelTeleporter.zza(android.os.Parcelable$Creator):com.google.android.gms.common.internal.safeparcel.SafeParcelable");
    }

    protected <T> ParcelFileDescriptor zzf(final byte[] bArr) {
        final ParcelFileDescriptor.AutoCloseOutputStream autoCloseOutputStream;
        try {
            ParcelFileDescriptor[] parcelFileDescriptorArrCreatePipe = ParcelFileDescriptor.createPipe();
            autoCloseOutputStream = new ParcelFileDescriptor.AutoCloseOutputStream(parcelFileDescriptorArrCreatePipe[1]);
            try {
                new Thread(new Runnable() { // from class: com.google.android.gms.ads.internal.request.LargeParcelTeleporter.1
                    /* JADX WARN: Code duplicated, block: B:18:0x003e  */
                    /* JADX WARN: Code duplicated, block: B:20:0x0044  */
                    @Override // java.lang.Runnable
                    public void run() throws Throwable {
                        DataOutputStream dataOutputStream;
                        try {
                            dataOutputStream = new DataOutputStream(autoCloseOutputStream);
                            try {
                                try {
                                    dataOutputStream.writeInt(bArr.length);
                                    dataOutputStream.write(bArr);
                                    if (dataOutputStream == null) {
                                        zzna.zzb(autoCloseOutputStream);
                                    } else {
                                        zzna.zzb(dataOutputStream);
                                    }
                                } catch (IOException e) {
                                    e = e;
                                    zzin.zzb("Error transporting the ad response", e);
                                    zzr.zzbF().zzb((Throwable) e, true);
                                    if (dataOutputStream == null) {
                                        zzna.zzb(autoCloseOutputStream);
                                    } else {
                                        zzna.zzb(dataOutputStream);
                                    }
                                }
                            } catch (Throwable th) {
                                th = th;
                                if (dataOutputStream == null) {
                                    zzna.zzb(autoCloseOutputStream);
                                } else {
                                    zzna.zzb(dataOutputStream);
                                }
                                throw th;
                            }
                        } catch (IOException e2) {
                            e = e2;
                            dataOutputStream = null;
                        } catch (Throwable th2) {
                            th = th2;
                            dataOutputStream = null;
                            if (dataOutputStream == null) {
                                zzna.zzb(autoCloseOutputStream);
                            } else {
                                zzna.zzb(dataOutputStream);
                            }
                            throw th;
                        }
                    }
                }).start();
                return parcelFileDescriptorArrCreatePipe[0];
            } catch (IOException e) {
                e = e;
                zzin.zzb("Error transporting the ad response", e);
                zzr.zzbF().zzb((Throwable) e, true);
                zzna.zzb(autoCloseOutputStream);
                return null;
            }
        } catch (IOException e2) {
            e = e2;
            autoCloseOutputStream = null;
        }
    }
}
