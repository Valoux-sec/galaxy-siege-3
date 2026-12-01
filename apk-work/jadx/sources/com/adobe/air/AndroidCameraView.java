package com.adobe.air;

import android.content.Context;
import android.view.SurfaceHolder;
import android.view.SurfaceView;

/* JADX INFO: compiled from: AndroidCamera.java */
/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
class AndroidCameraView extends SurfaceView implements SurfaceHolder.Callback {
    private AndroidActivityWrapper mActivityWrapper;
    private boolean mRecreating;

    public AndroidCameraView(Context context, AndroidActivityWrapper wrapper) {
        super(context);
        this.mActivityWrapper = null;
        this.mRecreating = false;
        this.mActivityWrapper = wrapper;
        getHolder().setType(3);
        setZOrderMediaOverlay(false);
        getHolder().addCallback(this);
    }

    @Override // android.view.SurfaceHolder.Callback
    public void surfaceChanged(SurfaceHolder holder, int format, int width, int height) {
    }

    @Override // android.view.SurfaceHolder.Callback
    public void surfaceCreated(SurfaceHolder holder) {
        this.mActivityWrapper.planeStepCascade();
    }

    @Override // android.view.SurfaceHolder.Callback
    public void surfaceDestroyed(SurfaceHolder holder) {
        this.mActivityWrapper.planeBreakCascade();
    }
}
