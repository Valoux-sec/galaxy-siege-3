package com.adobe.air.utils;

import android.util.Log;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AIRLogger {
    static boolean g_enableReleaseLogging = false;
    private static String mflag = Utils.GetExternalStorageDirectory() + "/.AIR/enable_logging";

    public static void Enable(boolean enable) {
        g_enableReleaseLogging = enable;
        Log.v("Release Logging: ", "enabled = " + g_enableReleaseLogging);
    }

    public static boolean isEnabled() {
        return g_enableReleaseLogging;
    }

    public static int d(String tag, String msg, Throwable tr) {
        if (g_enableReleaseLogging) {
            return Log.d(tag, msg, tr);
        }
        return 0;
    }

    public static int d(String tag, String msg) {
        if (g_enableReleaseLogging) {
            return Log.d(tag, msg);
        }
        return 0;
    }

    public static int e(String tag, String msg) {
        if (g_enableReleaseLogging) {
            return Log.e(tag, msg);
        }
        return 0;
    }

    public static int e(String tag, String msg, Throwable tr) {
        if (g_enableReleaseLogging) {
            return Log.e(tag, msg, tr);
        }
        return 0;
    }

    public static int i(String tag, String msg, Throwable tr) {
        if (g_enableReleaseLogging) {
            return Log.i(tag, msg, tr);
        }
        return 0;
    }

    public static int i(String tag, String msg) {
        if (g_enableReleaseLogging) {
            return Log.i(tag, msg);
        }
        return 0;
    }

    public static int v(String tag, String msg, Throwable tr) {
        if (g_enableReleaseLogging) {
            return Log.v(tag, msg, tr);
        }
        return 0;
    }

    public static int v(String tag, String msg) {
        if (g_enableReleaseLogging) {
            return Log.v(tag, msg);
        }
        return 0;
    }

    public static int w(String tag, String msg) {
        if (g_enableReleaseLogging) {
            return Log.w(tag, msg);
        }
        return 0;
    }

    public static int w(String tag, Throwable tr) {
        if (g_enableReleaseLogging) {
            return Log.w(tag, tr);
        }
        return 0;
    }

    public static int w(String tag, String msg, Throwable tr) {
        if (g_enableReleaseLogging) {
            return Log.w(tag, msg, tr);
        }
        return 0;
    }

    public static int println(int priority, String tag, String msg) {
        if (g_enableReleaseLogging) {
            return Log.println(priority, tag, msg);
        }
        return 0;
    }

    public static boolean isLoggable(String tag, int level) {
        if (g_enableReleaseLogging) {
            return Log.isLoggable(tag, level);
        }
        return false;
    }
}
