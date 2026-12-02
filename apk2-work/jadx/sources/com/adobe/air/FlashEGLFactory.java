package com.adobe.air;

import android.os.Build;

/* JADX INFO: loaded from: classes.dex */
public class FlashEGLFactory {

    public enum FlashEGLType {
        FLASHEGL10,
        FLASHEGL14
    }

    private FlashEGLFactory() {
    }

    public static FlashEGL CreateFlashEGL() {
        FlashEGLType type = FlashEGLType.FLASHEGL10;
        if (Build.VERSION.SDK_INT >= 21 || Build.VERSION.CODENAME.equals("L")) {
            type = FlashEGLType.FLASHEGL14;
        }
        return CreateFlashEGL(type);
    }

    public static FlashEGL CreateFlashEGL(FlashEGLType type) {
        switch (type) {
            case FLASHEGL14:
                FlashEGL egl = new FlashEGL10();
                return egl;
            default:
                FlashEGL egl2 = new FlashEGL10();
                return egl2;
        }
    }
}
