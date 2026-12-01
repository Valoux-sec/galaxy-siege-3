package com.adobe.air;

import android.content.Context;
import android.graphics.Bitmap;
import android.view.SurfaceHolder;
import java.util.concurrent.Semaphore;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AIRWindowThreadedSurfaceView extends AIRWindowSurfaceView {
    public final Semaphore drawSemaphore;
    private DrawThread thread;

    public AIRWindowThreadedSurfaceView(Context context, AndroidActivityWrapper aActivityWrapper) {
        super(context, aActivityWrapper);
        this.thread = null;
        this.drawSemaphore = new Semaphore(0);
        Init(context);
    }

    protected void Init(Context context) {
        this.thread = new DrawThread(this, this.mSurfaceHolder, context);
    }

    @Override // com.adobe.air.AIRWindowSurfaceView, android.view.SurfaceHolder.Callback
    public void surfaceCreated(SurfaceHolder holder) {
        super.surfaceCreated(holder);
        this.thread.setRunning(true);
        if (!this.thread.isAlive()) {
            try {
                this.thread.start();
            } catch (Exception e) {
            }
        }
    }

    @Override // com.adobe.air.AIRWindowSurfaceView, android.view.SurfaceHolder.Callback
    public void surfaceChanged(SurfaceHolder holder, int format, int width, int height) {
        super.surfaceChanged(holder, format, width, height);
    }

    @Override // com.adobe.air.AIRWindowSurfaceView, android.view.SurfaceHolder.Callback
    public void surfaceDestroyed(SurfaceHolder holder) {
        super.surfaceDestroyed(holder);
        boolean retry = true;
        this.thread.setRunning(false);
        while (retry && this.thread.isAlive()) {
            try {
                this.thread.join();
                retry = false;
            } catch (InterruptedException e) {
            }
        }
    }

    @Override // com.adobe.air.AIRWindowSurfaceView
    public void drawBitmap(int srcX, int srcY, int srcWd, int srcHt, Bitmap bm) {
        this.thread.requestDraw(srcX, srcY, srcWd, srcHt, bm);
        try {
            this.drawSemaphore.acquire();
        } catch (Exception e) {
        }
    }

    @Override // com.adobe.air.AIRWindowSurfaceView
    public void drawBitmap(int srcX, int srcY, int srcWd, int srcHt, Bitmap bm, int dstX, int dstY, int dstWd, int dstHt, boolean fullsc, int bgColor) {
        this.thread.requestDraw(srcX, srcY, srcWd, srcHt, bm, dstX, dstY, dstWd, dstHt, fullsc, bgColor);
        try {
            this.drawSemaphore.acquire();
        } catch (Exception e) {
        }
    }
}
