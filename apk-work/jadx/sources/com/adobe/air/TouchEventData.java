package com.adobe.air;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class TouchEventData {
    public float mContactX;
    public float mContactY;
    public float[] mHistory;
    public boolean mIsPrimaryPoint;
    public int mMetaState;
    public int mPointerID;
    public float mPressure;
    public int mTouchEventType;
    public float mXCoord;
    public float mYCoord;

    public TouchEventData(int touchEventType, float xCoord, float yCoord, float pressure, int pointerID, float contactX, float contactY, boolean isPrimaryPoint, float[] history, int metaState) {
        this.mTouchEventType = touchEventType;
        this.mXCoord = xCoord;
        this.mYCoord = yCoord;
        this.mPressure = pressure;
        this.mPointerID = pointerID;
        this.mContactX = contactX;
        this.mContactY = contactY;
        this.mIsPrimaryPoint = isPrimaryPoint;
        this.mHistory = history;
        this.mMetaState = metaState;
    }
}
