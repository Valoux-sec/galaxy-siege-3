package com.google.android.gms.ads.internal.overlay;

import com.google.android.gms.internal.zzhb;
import com.google.android.gms.internal.zzir;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
@zzhb
class zzu implements Runnable {
    private boolean mCancelled = false;
    private zzk zzFo;

    zzu(zzk zzkVar) {
        this.zzFo = zzkVar;
    }

    public void cancel() {
        this.mCancelled = true;
        zzir.zzMc.removeCallbacks(this);
    }

    @Override // java.lang.Runnable
    public void run() {
        if (this.mCancelled) {
            return;
        }
        this.zzFo.zzfF();
        zzfQ();
    }

    public void zzfQ() {
        zzir.zzMc.postDelayed(this, 250L);
    }
}
