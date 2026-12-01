package com.adobe.air;

import android.content.Context;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import com.adobe.air.utils.Utils;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class AIRSharedPref {
    private static final String LOG_TAG = "AIRSharedPref";
    private static String SP_CONFIG_REQUEST_TIME = "AIRSharedPref.ConfigRequestTime";
    private static String SP_CONFIG_REQUEST_TIME_DEFAULT = null;
    private static String SP_CONFIG_DATA = "AIRSharedPref.ConfigData";
    private static String SP_CONFIG_DATA_DEFAULT = "\n";

    private static String getPreferencesKey() {
        return Utils.getRuntimePackageName() + ".AIRSharedPref";
    }

    public static String getConfigRequestTime(Context callerContext) {
        String time = SP_CONFIG_REQUEST_TIME_DEFAULT;
        try {
            Context runtimeContext = callerContext.createPackageContext(Utils.getRuntimePackageName(), 4);
            SharedPreferences s = runtimeContext.getSharedPreferences(getPreferencesKey(), 1);
            time = s.getString(SP_CONFIG_REQUEST_TIME, SP_CONFIG_REQUEST_TIME_DEFAULT);
        } catch (PackageManager.NameNotFoundException e) {
        } catch (ClassCastException e2) {
        }
        if (time != SP_CONFIG_REQUEST_TIME_DEFAULT) {
        }
        return time;
    }

    public static String getConfigData(Context callerContext) {
        String configData = SP_CONFIG_DATA_DEFAULT;
        try {
            Context runtimeContext = callerContext.createPackageContext(Utils.getRuntimePackageName(), 4);
            SharedPreferences s = runtimeContext.getSharedPreferences(getPreferencesKey(), 1);
            configData = s.getString(SP_CONFIG_DATA, SP_CONFIG_DATA_DEFAULT);
        } catch (PackageManager.NameNotFoundException e) {
        } catch (ClassCastException e2) {
        }
        if (configData != SP_CONFIG_DATA_DEFAULT) {
        }
        return configData;
    }

    public static boolean setConfigRequestTime(Context callerContext, String time) {
        SharedPreferences s = callerContext.getSharedPreferences(getPreferencesKey(), 1);
        SharedPreferences.Editor editor = s.edit();
        editor.putString(SP_CONFIG_REQUEST_TIME, time);
        return editor.commit();
    }

    public static boolean setConfigData(Context callerContext, String configData) {
        SharedPreferences s = callerContext.getSharedPreferences(getPreferencesKey(), 1);
        SharedPreferences.Editor editor = s.edit();
        editor.putString(SP_CONFIG_DATA, configData);
        return editor.commit();
    }
}
