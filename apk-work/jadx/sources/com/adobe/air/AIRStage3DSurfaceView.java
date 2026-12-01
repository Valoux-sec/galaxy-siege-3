package com.adobe.air;

import android.content.Context;
import android.view.SurfaceHolder;
import android.view.SurfaceView;
import android.view.ViewGroup;
import android.view.ViewTreeObserver;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AIRStage3DSurfaceView extends SurfaceView implements SurfaceHolder.Callback {
    private static final String TAG = "com.adobe.air";
    private AndroidActivityWrapper mActivityWrapper;
    private long mFPInstance;
    private boolean mInit;
    private boolean mSurfaceValid;
    private int mXmax;
    private int mXmin;
    private int mYmax;
    private int mYmin;
    private ViewTreeObserver.OnGlobalLayoutListener m_layOutListener;

    private native void nativeSurfaceChanged(long j, int i, int i2);

    private native void nativeSurfaceCreated(long j);

    /* JADX INFO: Access modifiers changed from: private */
    public native void nativeSurfaceLayoutChanged(long j);

    private native void nativeSurfaceLost(long j);

    public AIRStage3DSurfaceView(Context context, AndroidActivityWrapper wrapper, long fpinstance) {
        super(context);
        this.mActivityWrapper = null;
        this.mFPInstance = 0L;
        this.mInit = false;
        this.mSurfaceValid = false;
        this.mXmin = 0;
        this.mYmin = 0;
        this.mXmax = 16;
        this.mYmax = 16;
        this.m_layOutListener = null;
        setFPInstance(context, wrapper, fpinstance);
        setWillNotDraw(false);
        setEnabled(true);
        setClickable(false);
        setFocusable(false);
        setFocusableInTouchMode(false);
        setLayoutParams(new ViewGroup.LayoutParams(-2, -2));
        if (AndroidActivityWrapper.isGingerbread()) {
            getHolder().setFormat(2);
        } else {
            getHolder().setFormat(1);
        }
        getHolder().addCallback(this);
        setZOrderOnTop(false);
        this.mActivityWrapper.registerPlane(this, 6);
    }

    @Override // android.view.SurfaceView, android.view.View
    protected void onMeasure(int widthMeasureSpec, int heightMeasureSpec) {
        setMeasuredDimension(this.mXmax - this.mXmin, this.mYmax - this.mYmin);
    }

    public void setPlanePosition(int xmin, int ymin, int xmax, int ymax) {
        this.mXmin = xmin;
        this.mYmin = ymin;
        this.mXmax = xmax;
        this.mYmax = ymax;
        layout(xmin, ymin, xmax, ymax);
    }

    public boolean setFPInstance(Context context, AndroidActivityWrapper wrapper, long fpinstance) {
        this.mActivityWrapper = wrapper;
        this.mFPInstance = fpinstance;
        if (this.mFPInstance != 0) {
            this.mActivityWrapper.registerPlane(this, 6);
        } else {
            this.mActivityWrapper.unregisterPlane(6);
        }
        return this.mSurfaceValid;
    }

    @Override // android.view.SurfaceHolder.Callback
    public void surfaceChanged(SurfaceHolder holder, int format, int width, int height) {
        if (this.mFPInstance != 0) {
            nativeSurfaceChanged(this.mFPInstance, width, height);
        }
    }

    @Override // android.view.SurfaceHolder.Callback
    public void surfaceCreated(SurfaceHolder holder) {
        this.mSurfaceValid = true;
        if (this.mFPInstance != 0) {
            nativeSurfaceCreated(this.mFPInstance);
        }
        this.mActivityWrapper.planeStepCascade();
        ViewTreeObserver viewObserver = getViewTreeObserver();
        if (viewObserver.isAlive()) {
            if (this.m_layOutListener == null) {
                this.m_layOutListener = new ViewTreeObserver.OnGlobalLayoutListener() { // from class: com.adobe.air.AIRStage3DSurfaceView.1
                    @Override // android.view.ViewTreeObserver.OnGlobalLayoutListener
                    public void onGlobalLayout() {
                        if (AIRStage3DSurfaceView.this.mFPInstance != 0) {
                            AIRStage3DSurfaceView.this.nativeSurfaceLayoutChanged(AIRStage3DSurfaceView.this.mFPInstance);
                        }
                    }
                };
            }
            if (this.m_layOutListener != null) {
                viewObserver.addOnGlobalLayoutListener(this.m_layOutListener);
            }
        }
    }

    @Override // android.view.SurfaceHolder.Callback
    public void surfaceDestroyed(SurfaceHolder holder) {
        this.mSurfaceValid = false;
        if (this.mFPInstance != 0) {
            nativeSurfaceLost(this.mFPInstance);
        }
        this.mActivityWrapper.planeBreakCascade();
        ViewTreeObserver viewObserver = getViewTreeObserver();
        if (viewObserver.isAlive() && this.m_layOutListener != null) {
            viewObserver.removeGlobalOnLayoutListener(this.m_layOutListener);
        }
    }
}
