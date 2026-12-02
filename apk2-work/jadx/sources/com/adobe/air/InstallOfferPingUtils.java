package com.adobe.air;

import android.app.Activity;
import android.app.UiModeManager;

/* JADX INFO: loaded from: classes.dex */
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
