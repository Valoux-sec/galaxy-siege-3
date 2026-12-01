package com.google.android.gms.fitness.request;

import android.os.RemoteException;
import com.google.android.gms.fitness.data.BleDevice;
import java.util.HashMap;
import java.util.Map;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class zza extends zzq.zza {
    private final BleScanCallback zzaAy;

    /* JADX INFO: renamed from: com.google.android.gms.fitness.request.zza$zza, reason: collision with other inner class name */
    public static class C0069zza {
        private static final C0069zza zzaAz = new C0069zza();
        private final Map<BleScanCallback, zza> zzaAA = new HashMap();

        private C0069zza() {
        }

        public static C0069zza zzuJ() {
            return zzaAz;
        }

        public zza zza(BleScanCallback bleScanCallback) {
            zza zzaVar;
            synchronized (this.zzaAA) {
                zzaVar = this.zzaAA.get(bleScanCallback);
                if (zzaVar == null) {
                    zzaVar = new zza(bleScanCallback);
                    this.zzaAA.put(bleScanCallback, zzaVar);
                }
            }
            return zzaVar;
        }

        public zza zzb(BleScanCallback bleScanCallback) {
            zza zzaVar;
            synchronized (this.zzaAA) {
                zzaVar = this.zzaAA.get(bleScanCallback);
                if (zzaVar == null) {
                    zzaVar = new zza(bleScanCallback);
                }
            }
            return zzaVar;
        }
    }

    private zza(BleScanCallback bleScanCallback) {
        this.zzaAy = (BleScanCallback) com.google.android.gms.common.internal.zzx.zzz(bleScanCallback);
    }

    @Override // com.google.android.gms.fitness.request.zzq
    public void onDeviceFound(BleDevice device) throws RemoteException {
        this.zzaAy.onDeviceFound(device);
    }

    @Override // com.google.android.gms.fitness.request.zzq
    public void onScanStopped() throws RemoteException {
        this.zzaAy.onScanStopped();
    }
}
