package com.adobe.air;

import android.view.SurfaceView;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public interface FlashEGL {
    int CreateDummySurfaceAndContext();

    int CreateGLContext(boolean z);

    int CreateWindowSurface(SurfaceView surfaceView, int i);

    boolean DestroyGLContext();

    boolean DestroyWindowSurface();

    int[] GetConfigs(boolean z, boolean z2);

    int[] GetNumConfigs();

    int GetSurfaceHeight();

    int GetSurfaceWidth();

    boolean HasGLContext();

    int InitEGL();

    boolean IsARGBSurface();

    boolean IsBufferPreserve();

    boolean IsEmulator();

    int MakeGLCurrent();

    void ReleaseGPUResources();

    void SetConfig(int i);

    void SwapEGLBuffers();

    void TerminateEGL();
}
