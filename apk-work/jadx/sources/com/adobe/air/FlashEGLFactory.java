package com.adobe.air;

import android.os.Build;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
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
