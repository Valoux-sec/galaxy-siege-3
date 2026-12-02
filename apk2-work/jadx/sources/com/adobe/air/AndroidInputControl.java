package com.adobe.air;

/* JADX INFO: compiled from: AndroidInputManager.java */
/* JADX INFO: loaded from: classes.dex */
class AndroidInputControl {
    private int mCode;
    private long mInternalReference;
    private float mMaxValue;
    private float mMinValue;
    private ControlType mType;
    private float mValue = 0.0f;

    private native void OnValueChange(long j, float f);

    public AndroidInputControl(ControlType type, int code, float minValue, float maxValue) {
        this.mCode = 0;
        this.mMinValue = 0.0f;
        this.mMaxValue = 0.0f;
        this.mType = type;
        this.mCode = code;
        this.mMinValue = minValue;
        this.mMaxValue = maxValue;
    }

    public void setInternalReference(long objRef) {
        this.mInternalReference = objRef;
    }

    public int getType() {
        return this.mType.ordinal();
    }

    public int getCode() {
        return this.mCode;
    }

    public float getValue() {
        return this.mValue;
    }

    public float getMinValue() {
        return this.mMinValue;
    }

    public float getMaxValue() {
        return this.mMaxValue;
    }

    public String getId() {
        return this.mType.name() + "_" + this.mCode;
    }

    public void setData(float value) {
        if (this.mValue != value) {
            this.mValue = value;
            OnValueChange(this.mInternalReference, this.mValue);
        }
    }
}
