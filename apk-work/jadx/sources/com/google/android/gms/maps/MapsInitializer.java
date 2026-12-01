package com.google.android.gms.maps;

import android.content.Context;
import android.os.RemoteException;
import com.google.android.gms.common.GooglePlayServicesNotAvailableException;
import com.google.android.gms.common.internal.zzx;
import com.google.android.gms.maps.internal.zzad;
import com.google.android.gms.maps.internal.zzc;
import com.google.android.gms.maps.model.BitmapDescriptorFactory;
import com.google.android.gms.maps.model.RuntimeRemoteException;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class MapsInitializer {
    private static boolean zznY = false;

    private MapsInitializer() {
    }

    public static synchronized int initialize(Context context) {
        int i = 0;
        synchronized (MapsInitializer.class) {
            try {
                zzx.zzb(context, "Context is null");
                if (!zznY) {
                    try {
                        zza(zzad.zzaO(context));
                        zznY = true;
                    } catch (GooglePlayServicesNotAvailableException e) {
                        i = e.errorCode;
                    }
                }
            } catch (Throwable th) {
                throw th;
            }
        }
        return i;
    }

    public static void zza(zzc zzcVar) {
        try {
            CameraUpdateFactory.zza(zzcVar.zzAe());
            BitmapDescriptorFactory.zza(zzcVar.zzAf());
        } catch (RemoteException e) {
            throw new RuntimeRemoteException(e);
        }
    }
}
