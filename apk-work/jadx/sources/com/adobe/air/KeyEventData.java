package com.adobe.air;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class KeyEventData {
    boolean mAlt;
    int mKeyAction;
    int mKeyCode;
    boolean mShift;
    boolean mSym;
    int mUnicode;

    public KeyEventData(int inKeyAction, int inKeyCode, int unicode, boolean alt, boolean shift, boolean sym) {
        this.mKeyAction = inKeyAction;
        this.mKeyCode = inKeyCode;
        this.mUnicode = unicode;
        this.mAlt = alt;
        this.mShift = shift;
        this.mSym = sym;
    }
}
