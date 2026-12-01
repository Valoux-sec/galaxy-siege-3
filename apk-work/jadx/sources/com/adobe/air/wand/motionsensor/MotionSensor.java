package com.adobe.air.wand.motionsensor;

import android.app.Activity;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public abstract class MotionSensor {
    protected static final String LOG_TAG = "MotionSensor";
    protected Activity mActivity;
    protected Sensor mSensor;
    protected SensorManager mSensorManager;
    protected SensorEventListener mSensorEventListener = null;
    protected boolean mRegistered = false;
    protected int mSensorDelay = 1;

    public interface Listener {
        void onSensorChanged(float[] fArr, long j);
    }

    public MotionSensor(Activity activity, int sensorType) {
        this.mSensorManager = null;
        this.mSensor = null;
        this.mActivity = null;
        this.mActivity = activity;
        this.mSensorManager = (SensorManager) this.mActivity.getSystemService("sensor");
        this.mSensor = this.mSensorManager.getDefaultSensor(sensorType);
        if (this.mSensor != null) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public float[] getScreenOrientedValues(float[] values) {
        float[] values2 = (float[]) values.clone();
        int rotation = this.mActivity.getWindowManager().getDefaultDisplay().getRotation();
        if (rotation != 0) {
            if (rotation == 2) {
                values2[0] = -values2[0];
                values2[1] = -values2[1];
            } else if (rotation == 1) {
                float newY = values2[0];
                values2[0] = -values2[1];
                values2[1] = newY;
            } else if (rotation == 3) {
                float newY2 = -values2[0];
                values2[0] = values2[1];
                values2[1] = newY2;
            }
        }
        return values2;
    }

    public void setListener(final Listener listener) {
        boolean wasRegistered = this.mRegistered;
        stop();
        this.mSensorEventListener = listener == null ? null : new SensorEventListener() { // from class: com.adobe.air.wand.motionsensor.MotionSensor.1
            @Override // android.hardware.SensorEventListener
            public void onSensorChanged(SensorEvent sensorevent) {
                listener.onSensorChanged(MotionSensor.this.getScreenOrientedValues(sensorevent.values), sensorevent.timestamp);
            }

            @Override // android.hardware.SensorEventListener
            public void onAccuracyChanged(Sensor sensor, int newAccuracy) {
            }
        };
        if (wasRegistered) {
            start();
        }
    }

    public void start(int sensorDelay) {
        if (!this.mRegistered && this.mSensor != null) {
            this.mSensorDelay = sensorDelay * 1000;
            start();
        }
    }

    public void start() {
        if (!this.mRegistered && this.mSensor != null) {
            this.mRegistered = this.mSensorManager.registerListener(this.mSensorEventListener, this.mSensor, this.mSensorDelay);
            if (this.mRegistered) {
            }
        }
    }

    public void stop() {
        if (this.mRegistered) {
            this.mSensorManager.unregisterListener(this.mSensorEventListener, this.mSensor);
            this.mRegistered = false;
        }
    }

    public boolean available() {
        return this.mSensor != null;
    }

    public boolean active() {
        return this.mRegistered;
    }

    public void dispose() {
        stop();
        setListener(null);
        this.mSensor = null;
        this.mSensorManager = null;
        this.mActivity = null;
    }
}
