package com.adobe.air;

import android.app.Activity;
import android.app.UiModeManager;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class InstallOfferPingUtils {
    private static final String LOG_TAG = "InstallOfferPingUtils";

    private static boolean isAndroidTV(Activity activity) {
        try {
            UiModeManager uiModeManager = (UiModeManager) activity.getSystemService("uimode");
            return uiModeManager.getCurrentModeType() == 4;
        } catch (Exception e) {
            return false;
        }
    }

    public static void PingAndExit(Activity activity, String baseUrl, boolean installClicked, boolean update, boolean exit) {
    }
}
