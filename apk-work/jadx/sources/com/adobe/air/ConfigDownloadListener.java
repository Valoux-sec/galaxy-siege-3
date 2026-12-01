package com.adobe.air;

import android.app.Activity;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.res.Configuration;
import android.os.Bundle;
import android.os.SystemClock;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
class ConfigDownloadListener {
    private static ConfigDownloadListener sListener = null;
    private static String LOG_TAG = "ConfigDownloadListener";
    private BroadcastReceiver mDownloadConfigRecv = new BroadcastReceiver() { // from class: com.adobe.air.ConfigDownloadListener.1
        private String LOG_TAG = "ConfigDownloadListenerBR";

        @Override // android.content.BroadcastReceiver
        public void onReceive(Context context, Intent intent) {
            AndroidActivityWrapper actWrap;
            if (intent.getAction().equals(AIRService.INTENT_CONFIG_DOWNLOADED)) {
                boolean applyConfig = false;
                if (isInitialStickyBroadcast()) {
                    Bundle extras = intent.getExtras();
                    if (extras != null) {
                        long downloadTime = extras.getLong(AIRService.EXTRA_DOWNLOAD_TIME);
                        if (ConfigDownloadListener.this.lastPauseTime < downloadTime) {
                            applyConfig = true;
                        }
                    }
                } else {
                    applyConfig = true;
                }
                if (applyConfig && (actWrap = AndroidActivityWrapper.GetAndroidActivityWrapper()) != null) {
                    actWrap.applyDownloadedConfig();
                }
            }
        }
    };
    private AndroidActivityWrapper.StateChangeCallback mActivityStateCB = new AndroidActivityWrapper.StateChangeCallback() { // from class: com.adobe.air.ConfigDownloadListener.2
        @Override // com.adobe.air.AndroidActivityWrapper.StateChangeCallback
        public void onActivityStateChanged(AndroidActivityWrapper.ActivityState state) {
            Activity act = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity();
            if (state == AndroidActivityWrapper.ActivityState.PAUSED) {
                act.unregisterReceiver(ConfigDownloadListener.this.mDownloadConfigRecv);
                ConfigDownloadListener.this.lastPauseTime = SystemClock.uptimeMillis();
            } else if (state == AndroidActivityWrapper.ActivityState.RESUMED) {
                act.registerReceiver(ConfigDownloadListener.this.mDownloadConfigRecv, new IntentFilter(AIRService.INTENT_CONFIG_DOWNLOADED));
            }
        }

        @Override // com.adobe.air.AndroidActivityWrapper.StateChangeCallback
        public void onConfigurationChanged(Configuration config) {
        }
    };
    private long lastPauseTime = SystemClock.uptimeMillis();

    private ConfigDownloadListener() {
        AndroidActivityWrapper.GetAndroidActivityWrapper().addActivityStateChangeListner(this.mActivityStateCB);
    }

    public static ConfigDownloadListener GetConfigDownloadListener() {
        if (sListener == null) {
            sListener = new ConfigDownloadListener();
        }
        return sListener;
    }
}
