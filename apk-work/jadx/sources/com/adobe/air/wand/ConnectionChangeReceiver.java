package com.adobe.air.wand;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import com.adobe.air.wand.connection.Connection;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class ConnectionChangeReceiver extends BroadcastReceiver {
    private static Connection mWandConn = null;

    public static void resisterWandConnection(Connection conn) {
        mWandConn = conn;
    }

    public static void unresisterWandConnection() {
        mWandConn = null;
    }

    @Override // android.content.BroadcastReceiver
    public void onReceive(Context context, Intent intent) {
        if (mWandConn != null) {
            mWandConn.onConnectionChanged();
        }
    }
}
