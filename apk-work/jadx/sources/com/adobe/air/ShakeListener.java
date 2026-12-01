package com.adobe.air;

import android.content.Context;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class ShakeListener implements SensorEventListener {
    private static final int FORCE_THRESHOLD = 1200;
    private static final int SHAKE_COUNT = 2;
    private static final int SHAKE_DURATION = 1000;
    private static final int SHAKE_TIMEOUT = 500;
    private static final int TIME_THRESHOLD = 100;
    private Context mContext;
    private Sensor mAccelerometer = null;
    private SensorManager mSensorMgr = null;
    private float mLastX = -1.0f;
    private float mLastY = -1.0f;
    private float mLastZ = -1.0f;
    private long mLastTime = 0;
    private Listener mListener = null;
    private int mShakeCount = 0;
    private long mLastShake = 0;
    private long mLastForce = 0;

    public interface Listener {
        void onShake();
    }

    public ShakeListener(Context context) throws Exception {
        this.mContext = null;
        if (context == null) {
            throw new Exception("Invalid context");
        }
        this.mContext = context;
        resume();
    }

    public void registerListener(Listener listener) {
        this.mListener = listener;
    }

    public void unregisterListener() {
        this.mListener = null;
    }

    public void resume() throws Exception {
        if (this.mSensorMgr == null) {
            this.mAccelerometer = null;
            this.mSensorMgr = (SensorManager) this.mContext.getSystemService("sensor");
            if (this.mSensorMgr == null) {
                throw new UnsupportedOperationException("Sensors not supported");
            }
            this.mAccelerometer = this.mSensorMgr.getDefaultSensor(1);
            if (this.mAccelerometer == null) {
                this.mSensorMgr = null;
                throw new UnsupportedOperationException("Accelerometer is not supported");
            }
            boolean supported = this.mSensorMgr.registerListener(this, this.mAccelerometer, 2);
            if (!supported) {
                this.mSensorMgr = null;
                this.mAccelerometer = null;
                throw new UnsupportedOperationException("Accelerometer is not supported");
            }
        }
    }

    public void pause() {
        if (this.mSensorMgr != null && this.mAccelerometer != null) {
            this.mSensorMgr.unregisterListener(this, this.mAccelerometer);
            this.mSensorMgr = null;
            this.mAccelerometer = null;
        }
    }

    @Override // android.hardware.SensorEventListener
    public void onAccuracyChanged(Sensor sensor, int accuracy) {
    }

    @Override // android.hardware.SensorEventListener
    public void onSensorChanged(SensorEvent event) {
        long now = System.currentTimeMillis();
        if (now - this.mLastForce > 500) {
            this.mShakeCount = 0;
        }
        if (now - this.mLastTime > 100) {
            long diff = now - this.mLastTime;
            float force = (event.values[0] - this.mLastX) * (event.values[0] - this.mLastX);
            if (((float) ((Math.sqrt((force + ((event.values[1] - this.mLastY) * (event.values[1] - this.mLastY))) + ((event.values[2] - this.mLastZ) * (event.values[2] - this.mLastZ))) / diff) * 10000.0d)) > 1200.0f) {
                int i = this.mShakeCount + 1;
                this.mShakeCount = i;
                if (i >= 2 && now - this.mLastShake > 1000) {
                    this.mLastShake = now;
                    this.mShakeCount = 0;
                    if (this.mListener != null) {
                        this.mListener.onShake();
                    }
                }
                this.mLastForce = now;
            }
            this.mLastTime = now;
            this.mLastX = event.values[0];
            this.mLastY = event.values[1];
            this.mLastZ = event.values[2];
        }
    }
}
