package com.adobe.air;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.net.NetworkInfo;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AndroidNetworkDetector {
    private static final String NET_DETECT_TAG = "AndroidNetworkDetector";
    private BroadcastReceiver mReceiver;
    private long objReference;
    private boolean registered = false;

    /* JADX INFO: Access modifiers changed from: private */
    public native void callOnNetworkChange(long j);

    public void RegisterForNetworkChange(Context context, long objRef) {
        if (!this.registered) {
            try {
                this.mReceiver = new BroadcastReceiver() { // from class: com.adobe.air.AndroidNetworkDetector.1
                    @Override // android.content.BroadcastReceiver
                    public void onReceive(Context context2, Intent intent) {
                        if (!isInitialStickyBroadcast()) {
                            NetworkInfo nwInfo = (NetworkInfo) intent.getParcelableExtra("networkInfo");
                            if (nwInfo != null) {
                                nwInfo.getDetailedState();
                            }
                            AndroidNetworkDetector.this.callOnNetworkChange(AndroidNetworkDetector.this.objReference);
                        }
                    }
                };
                this.objReference = objRef;
                IntentFilter filter = new IntentFilter();
                filter.addAction("android.net.conn.CONNECTIVITY_CHANGE");
                context.registerReceiver(this.mReceiver, filter);
                this.registered = true;
            } catch (Exception e) {
            }
        }
    }
}
