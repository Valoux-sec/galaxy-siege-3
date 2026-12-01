package com.adobe.fre;

import java.nio.ByteBuffer;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class FREByteArray extends FREObject {
    private long m_dataPointer;

    public native void acquire() throws IllegalStateException, FREInvalidObjectException, FREWrongThreadException;

    public native ByteBuffer getBytes() throws IllegalStateException, FREInvalidObjectException, FREWrongThreadException;

    public native long getLength() throws IllegalStateException, FREInvalidObjectException, FREWrongThreadException;

    public native void release() throws IllegalStateException, FREInvalidObjectException, FREWrongThreadException;

    private FREByteArray(FREObject.CFREObjectWrapper obj) {
        super(obj);
    }

    protected FREByteArray() throws IllegalStateException, FREInvalidObjectException, FREASErrorException, FRENoSuchNameException, FREWrongThreadException, FRETypeMismatchException {
        super("flash.utils.ByteArray", null);
    }

    public static FREByteArray newByteArray() throws IllegalStateException, FREASErrorException, FREWrongThreadException {
        try {
            return new FREByteArray();
        } catch (FREInvalidObjectException | FRENoSuchNameException | FRETypeMismatchException e) {
            return null;
        }
    }
}
