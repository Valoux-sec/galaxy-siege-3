package com.google.android.gms.ads.mediation;

import android.os.Bundle;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public interface MediationAdapter {

    public static class zza {
        private int zzOn;

        public zza zzS(int i) {
            this.zzOn = i;
            return this;
        }

        public Bundle zziw() {
            Bundle bundle = new Bundle();
            bundle.putInt("capabilities", this.zzOn);
            return bundle;
        }
    }

    void onDestroy();

    void onPause();

    void onResume();
}
