package com.adobe.air;

import android.os.Handler;
import android.os.Message;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class customHandler extends Handler {
    public static final int KEY_MSG_ID = 1121;
    public static final int TIME_OUT_MSG_ID = 1119;
    public static final int TOUCH_MSG_ID = 1120;

    public native void callTimeoutFunction(int i, int i2);

    public native boolean nativeOnKeyCallback(int i, int i2, int i3, boolean z, boolean z2, boolean z3);

    public native boolean nativeOnTouchCallback(int i, float f, float f2, float f3, int i2, float f4, float f5, boolean z, float[] fArr, int i3);

    @Override // android.os.Handler
    public void handleMessage(Message msg) {
        if (msg.what == 1119) {
            callTimeoutFunction(msg.arg1, msg.arg2);
            return;
        }
        if (msg.what == 1120) {
            TouchEventData touchObj = (TouchEventData) msg.obj;
            nativeOnTouchCallback(touchObj.mTouchEventType, touchObj.mXCoord, touchObj.mYCoord, touchObj.mPressure, touchObj.mPointerID, touchObj.mContactX, touchObj.mContactY, touchObj.mIsPrimaryPoint, touchObj.mHistory, touchObj.mMetaState);
        } else if (msg.what == 1121) {
            KeyEventData keyObj = (KeyEventData) msg.obj;
            nativeOnKeyCallback(keyObj.mKeyAction, keyObj.mKeyCode, keyObj.mUnicode, keyObj.mAlt, keyObj.mShift, keyObj.mSym);
        }
    }
}
