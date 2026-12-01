package com.adobe.air;

import android.content.Context;
import android.content.SharedPreferences;
import android.util.Base64;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
class AndroidEncryptedLocalStore {
    private static final String LOG_TAG = "AndroidELS -------";

    AndroidEncryptedLocalStore() {
    }

    public boolean setItem(String fileName, String key, byte[] bytesValue) throws OutOfMemoryError {
        String stringValue = Base64.encodeToString(bytesValue, 0);
        Context callerContext = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity().getApplicationContext();
        SharedPreferences.Editor editor = callerContext.getSharedPreferences(fileName, 0).edit();
        editor.putString(key, stringValue);
        return editor.commit();
    }

    public byte[] getItem(String fileName, String key) throws OutOfMemoryError {
        Context callerContext = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity().getApplicationContext();
        SharedPreferences sharedPrefs = callerContext.getSharedPreferences(fileName, 0);
        String stringValue = sharedPrefs.getString(key, null);
        if (stringValue == null) {
            return null;
        }
        byte[] bytesValue = Base64.decode(stringValue, 0);
        return bytesValue;
    }

    public boolean removeItem(String fileName, String key) {
        Context callerContext = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity().getApplicationContext();
        SharedPreferences.Editor editor = callerContext.getSharedPreferences(fileName, 0).edit();
        editor.remove(key);
        return editor.commit();
    }

    public boolean reset(String fileName) {
        Context callerContext = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity().getApplicationContext();
        SharedPreferences.Editor editor = callerContext.getSharedPreferences(fileName, 0).edit();
        editor.clear();
        return editor.commit();
    }
}
