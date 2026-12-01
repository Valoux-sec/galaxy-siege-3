package com.adobe.flashruntime.air;

import android.content.Context;
import android.view.SurfaceHolder;
import com.adobe.air.AndroidActivityWrapper;
import com.adobe.air.FlashEGL;
import com.adobe.air.FlashEGLFactory;
import com.adobe.flashruntime.shared.VideoView;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class VideoViewAIR extends VideoView {
    private static String kLogTag = "VideoViewAIR";
    protected AndroidActivityWrapper mActivityWrapper;
    private FlashEGL mVideoFlashEGL;

    /* JADX INFO: Access modifiers changed from: private */
    public native void nativeSetSurfaceSize(long j, int i, int i2);

    public VideoViewAIR(Context inContext, AndroidActivityWrapper inWrapper) {
        super(inContext);
        this.mVideoFlashEGL = null;
        this.mActivityWrapper = inWrapper;
        this.mActivityWrapper.registerPlane(this, 7);
        this.mActivityWrapper.planeStepCascade();
        getHolder().addCallback(new SurfaceHolder.Callback() { // from class: com.adobe.flashruntime.air.VideoViewAIR.1
            @Override // android.view.SurfaceHolder.Callback
            public void surfaceChanged(SurfaceHolder holder, int format, int width, int height) {
                VideoViewAIR.this.nativeSetSurfaceSize(VideoViewAIR.this.getFPInstance(), width, height);
            }

            @Override // android.view.SurfaceHolder.Callback
            public void surfaceCreated(SurfaceHolder holder) {
                VideoViewAIR.this.mActivityWrapper.planeStepCascade();
            }

            @Override // android.view.SurfaceHolder.Callback
            public void surfaceDestroyed(SurfaceHolder holder) {
                VideoViewAIR.this.mActivityWrapper.planeBreakCascade();
            }
        });
    }

    public FlashEGL getVideoEgl() {
        if (this.mVideoFlashEGL == null) {
            this.mVideoFlashEGL = FlashEGLFactory.CreateFlashEGL();
        }
        return this.mVideoFlashEGL;
    }
}
