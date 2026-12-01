package com.adobe.air;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.Bundle;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class FileChooserBroadcastReceiver extends BroadcastReceiver {
    public static final String TAG = FileChooserBroadcastReceiver.class.toString();

    public static native void SetFilename(String str);

    @Override // android.content.BroadcastReceiver
    public void onReceive(Context context, Intent intent) {
        Bundle resultextras = intent.getExtras();
        if (resultextras != null) {
        }
    }
}
