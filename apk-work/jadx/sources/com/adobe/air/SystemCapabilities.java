package com.adobe.air;

import android.content.Context;
import android.content.res.Configuration;
import android.content.res.Resources;
import android.graphics.PixelFormat;
import android.graphics.Point;
import android.os.Build;
import android.util.DisplayMetrics;
import android.view.Display;
import android.view.WindowManager;
import java.util.Arrays;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class SystemCapabilities {
    private static final String LOG_TAG = "SystemCapabilities";

    public static int GetScreenHRes(Context c2) {
        WindowManager wm = (WindowManager) c2.getSystemService("window");
        Display display = wm.getDefaultDisplay();
        Point size = new Point();
        display.getSize(size);
        return size.x;
    }

    public static int GetRealScreenHRes(Context c2) {
        WindowManager wm = (WindowManager) c2.getSystemService("window");
        Display display = wm.getDefaultDisplay();
        Point size = new Point();
        if (Build.VERSION.SDK_INT >= 17) {
            display.getRealSize(size);
        } else {
            display.getSize(size);
        }
        return size.x;
    }

    public static int GetScreenVRes(Context c2) {
        WindowManager wm = (WindowManager) c2.getSystemService("window");
        Display display = wm.getDefaultDisplay();
        Point size = new Point();
        display.getSize(size);
        return size.y;
    }

    public static int GetRealScreenVRes(Context c2) {
        WindowManager wm = (WindowManager) c2.getSystemService("window");
        Display display = wm.getDefaultDisplay();
        Point size = new Point();
        if (Build.VERSION.SDK_INT >= 17) {
            display.getRealSize(size);
        } else {
            display.getSize(size);
        }
        return size.y;
    }

    public static int GetScreenDPI(Context c2) {
        String[] strArrayModelNumbers = {"SCH-I800", "SPH-P100", "SC-01C", "GT-P1000", "GT-P1010", "GT-P1000R", "GT-P1000M", "SHW-M180W", "SHW-M180L", "SHW-M180K", "SHW-M180S", "SGH-I987", "SGH-t849"};
        String modelString = Build.MODEL;
        Arrays.sort(strArrayModelNumbers);
        if (Arrays.binarySearch(strArrayModelNumbers, modelString) >= 0) {
            return 160;
        }
        WindowManager wm = (WindowManager) c2.getSystemService("window");
        DisplayMetrics metrics = new DisplayMetrics();
        wm.getDefaultDisplay().getMetrics(metrics);
        return metrics.densityDpi;
    }

    public static int GetBitsPerPixel(Context c2) {
        WindowManager wm = (WindowManager) c2.getSystemService("window");
        Display disp = wm.getDefaultDisplay();
        PixelFormat info = new PixelFormat();
        PixelFormat.getPixelFormatInfo(disp.getPixelFormat(), info);
        return info.bitsPerPixel;
    }

    public static boolean HasTrackBall(Context c2) {
        Resources resources = c2.getResources();
        Configuration config = resources.getConfiguration();
        return config.navigation == 3;
    }
}
