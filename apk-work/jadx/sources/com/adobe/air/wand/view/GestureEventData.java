package com.adobe.air.wand.view;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class GestureEventData {
    public boolean mIsTransform;
    public float mOffsetX;
    public float mOffsetY;
    public int mPhase;
    public float mRotation;
    public float mScaleX;
    public float mScaleY;
    public int mType;
    public float mXCoord;
    public float mYCoord;

    public GestureEventData(int phase, int type, boolean isTransform, float xCoord, float yCoord, float scaleX, float scaleY, float rotation, float offsetX, float offsetY) {
        this.mPhase = 2;
        this.mType = 0;
        this.mXCoord = 0.0f;
        this.mYCoord = 0.0f;
        this.mScaleX = 1.0f;
        this.mScaleY = 1.0f;
        this.mIsTransform = true;
        this.mRotation = 0.0f;
        this.mOffsetX = 0.0f;
        this.mOffsetY = 0.0f;
        this.mPhase = phase;
        this.mType = type;
        this.mIsTransform = isTransform;
        this.mXCoord = xCoord;
        this.mYCoord = yCoord;
        this.mScaleX = scaleX;
        this.mScaleY = scaleY;
        this.mRotation = rotation;
        this.mOffsetX = offsetX;
        this.mOffsetY = offsetY;
    }
}
