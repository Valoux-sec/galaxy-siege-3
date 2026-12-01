package com.adobe.air;

import android.os.Build;
import android.os.SystemClock;
import android.view.KeyEvent;
import android.view.MotionEvent;
import com.adobe.air.utils.AIRLogger;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class Automation {
    public boolean dispatchTouchEvent(AIRWindowSurfaceView v, int touchType, float x, float y, float pressure, int pointerid, float contactX, float contactY, boolean primaryPoint, float[] history, int metaState) {
        if (Build.VERSION.SDK_INT < 9) {
            return false;
        }
        try {
            MotionEvent event = MotionEvent.obtain(SystemClock.uptimeMillis(), SystemClock.uptimeMillis(), touchType, x, y, metaState);
            v.onTouchEvent(event);
        } catch (Exception e) {
            AIRLogger.d("Automation", "[JP] dispatchTouchEvent caught " + e);
        }
        return true;
    }

    public boolean dispatchKeyEvent(AIRWindowSurfaceView v, int inKeyAction, int inKeyCode, int unicode, boolean alt, boolean shift, boolean sym) {
        if (Build.VERSION.SDK_INT < 9) {
            return false;
        }
        int metastate = alt ? 0 | 2 : 0;
        if (shift) {
            metastate |= 1;
        }
        if (sym) {
            metastate |= 4;
        }
        try {
            KeyEvent event = new KeyEvent(SystemClock.uptimeMillis(), SystemClock.uptimeMillis(), inKeyAction, inKeyCode, 0, metastate);
            if (inKeyAction == 0) {
                v.onKeyDown(inKeyCode, event);
            } else if (inKeyAction == 1) {
                v.onKeyUp(inKeyCode, event);
            }
        } catch (Exception e) {
            AIRLogger.d("Automation", "[JP] dispatchKeyEvent caught " + e);
        }
        return true;
    }
}
