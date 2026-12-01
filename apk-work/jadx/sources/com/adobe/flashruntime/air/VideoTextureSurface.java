package com.adobe.flashruntime.air;

import android.graphics.SurfaceTexture;
import android.os.Build;
import android.util.Log;
import android.view.Surface;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class VideoTextureSurface implements SurfaceTexture.OnFrameAvailableListener {
    private static final String TAG = "VideoSurfaceTexture";
    private boolean mAmCreated;
    private long mCPPInstance;
    private Surface mSurface;
    private int mTextureId;
    private SurfaceTexture mVideoTexture;
    private boolean mPlanePositionSet = false;
    private boolean mFrameAvailable = false;

    private native void nativeSetJavaTextureSurfaceReady(long j, boolean z);

    public VideoTextureSurface(int texName) {
        this.mAmCreated = false;
        this.mSurface = null;
        this.mTextureId = texName;
        this.mVideoTexture = new SurfaceTexture(this.mTextureId);
        this.mVideoTexture.setOnFrameAvailableListener(this);
        this.mSurface = new Surface(this.mVideoTexture);
        this.mAmCreated = true;
    }

    public boolean updateSurfaceTextureTexImage() {
        if (!this.mFrameAvailable) {
            return false;
        }
        this.mVideoTexture.updateTexImage();
        this.mFrameAvailable = false;
        return true;
    }

    @Override // android.graphics.SurfaceTexture.OnFrameAvailableListener
    public void onFrameAvailable(SurfaceTexture surfaceTexture) {
        this.mFrameAvailable = true;
        notifyNativeReadyForVideoTexture();
    }

    public void VideoPlaybackRestarted() {
    }

    public void setFPInstance(long inFPInstance) {
        Log.d(TAG, "Changing FP Instance from " + this.mCPPInstance + " to " + inFPInstance);
        this.mCPPInstance = inFPInstance;
    }

    public long getFPInstance() {
        return this.mCPPInstance;
    }

    public boolean useOverlay() {
        return Build.VERSION.SDK_INT >= 14;
    }

    void setNativeInstance(long instance) {
    }

    public Surface getSurface() {
        if (this.mAmCreated && useOverlay()) {
            return this.mSurface;
        }
        return null;
    }

    public void notifyNativeReadyForVideoTexture() {
        if (this.mCPPInstance != 0) {
            nativeSetJavaTextureSurfaceReady(this.mCPPInstance, this.mAmCreated);
        }
    }
}
