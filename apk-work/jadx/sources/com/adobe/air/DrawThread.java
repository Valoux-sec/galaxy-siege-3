package com.adobe.air;

import android.content.Context;
import android.graphics.Bitmap;
import android.os.Handler;
import android.os.Looper;
import android.os.Message;
import android.view.SurfaceHolder;

/* JADX INFO: compiled from: AIRWindowThreadedSurfaceView.java */
/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
class DrawThread extends Thread {
    private AIRWindowThreadedSurfaceView mView;
    private boolean mRun = false;
    private Handler mHandler = null;
    private Looper mLooper = null;

    public DrawThread(AIRWindowThreadedSurfaceView view, SurfaceHolder surfaceHolder, Context context) {
        this.mView = null;
        this.mView = view;
    }

    @Override // java.lang.Thread, java.lang.Runnable
    public void run() {
        Looper.prepare();
        this.mHandler = new Handler() { // from class: com.adobe.air.DrawThread.1
            @Override // android.os.Handler
            public void handleMessage(Message m) {
                if (m.what == 1009) {
                    DrawThread.this.draw((DrawRequest) m.obj);
                    DrawThread.this.mView.drawSemaphore.release();
                }
            }
        };
        this.mLooper = Looper.myLooper();
        Looper.loop();
    }

    public void requestDraw(int x, int y, int wd, int ht, Bitmap bm) {
        Message msg = new Message();
        msg.what = 1009;
        msg.obj = new DrawRequest(x, y, wd, ht, bm);
        this.mHandler.sendMessage(msg);
    }

    public void requestDraw(int x, int y, int wd, int ht, Bitmap bm, int dstX, int dstY, int dstWd, int dstHt, boolean fullsc, int bgColor) {
        Message msg = new Message();
        msg.what = 1009;
        msg.obj = new DrawRequest(x, y, wd, ht, bm, dstX, dstY, dstWd, dstHt, fullsc, bgColor);
        this.mHandler.sendMessage(msg);
    }

    public void setRunning(boolean run) {
        this.mRun = run;
        if (!this.mRun) {
            this.mLooper.quit();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void draw(DrawRequest req) {
        if (req.scale) {
            this.mView.drawScaled(req.x, req.y, req.wd, req.ht, req.bm, req.dstX, req.dstY, req.dstWd, req.dstHt, req.fullsc, req.bgColor);
        } else {
            this.mView.draw(req.x, req.y, req.wd, req.ht, req.bm);
        }
    }
}
