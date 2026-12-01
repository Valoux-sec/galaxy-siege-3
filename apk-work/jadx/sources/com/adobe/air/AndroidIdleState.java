package com.adobe.air;

import android.app.KeyguardManager;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.os.PowerManager;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AndroidIdleState {
    public static final int IDLE_STATE_NORMAL = 0;
    private static final String IDLE_STATE_TAG = "AndroidIdleState";
    public static final int IDLE_STATE_WAKEUP = 1;
    private static AndroidIdleState mIdleStateManager = null;
    private BroadcastReceiver sReceiver;
    private PowerManager.WakeLock mScreenBrightLock = null;
    private KeyguardManager.KeyguardLock mKeyGuardLock = null;
    private boolean mIsWakeUpLockHeld = false;
    private int mCurrentIdleState = 0;
    private boolean sScreenOn = true;

    public static AndroidIdleState GetIdleStateManager(Context c2) {
        if (mIdleStateManager == null) {
            mIdleStateManager = new AndroidIdleState(c2);
        }
        return mIdleStateManager;
    }

    private AndroidIdleState(Context c2) {
        this.sReceiver = null;
        if (this.sReceiver == null) {
            try {
                this.sReceiver = new BroadcastReceiver() { // from class: com.adobe.air.AndroidIdleState.1
                    @Override // android.content.BroadcastReceiver
                    public void onReceive(Context context, Intent intent) {
                        boolean screenOn = true;
                        if (intent.getAction().equals("android.intent.action.SCREEN_OFF")) {
                            screenOn = false;
                        } else if (intent.getAction().equals("android.intent.action.SCREEN_ON")) {
                            screenOn = true;
                        }
                        if (AndroidIdleState.this.sScreenOn != screenOn) {
                            AndroidIdleState.this.sScreenOn = screenOn;
                            AndroidActivityWrapper actWrapper = AndroidActivityWrapper.GetAndroidActivityWrapper();
                            actWrapper.onScreenStateChanged(AndroidIdleState.this.sScreenOn);
                        }
                    }
                };
                IntentFilter filter = new IntentFilter("android.intent.action.SCREEN_ON");
                filter.addAction("android.intent.action.SCREEN_OFF");
                c2.registerReceiver(this.sReceiver, filter);
            } catch (Exception e) {
            }
        }
    }

    public void ChangeIdleState(Context c2, int stateRequested) {
        try {
            if (stateRequested == 0) {
                releaseLock();
                this.mCurrentIdleState = 0;
                return;
            }
            if (this.mScreenBrightLock == null) {
                try {
                    PowerManager pm = (PowerManager) c2.getSystemService("power");
                    this.mScreenBrightLock = pm.newWakeLock(268435466, "DoNotDimScreen");
                    KeyguardManager keyManager = (KeyguardManager) c2.getSystemService("keyguard");
                    this.mKeyGuardLock = keyManager.newKeyguardLock("DoNotLockKeys");
                } catch (Exception e) {
                    this.mScreenBrightLock = null;
                    this.mKeyGuardLock = null;
                    return;
                }
            }
            this.mCurrentIdleState = 1;
            acquireLock();
        } catch (Exception e2) {
        }
    }

    public void acquireLock() {
        try {
            if (this.mCurrentIdleState == 1 && !this.mIsWakeUpLockHeld) {
                this.mScreenBrightLock.acquire();
                this.mKeyGuardLock.disableKeyguard();
                this.mIsWakeUpLockHeld = true;
            }
        } catch (Exception e) {
        }
    }

    public void releaseLock() {
        try {
            if (this.mCurrentIdleState == 1 && this.mIsWakeUpLockHeld) {
                this.mScreenBrightLock.release();
                this.mKeyGuardLock.reenableKeyguard();
                this.mIsWakeUpLockHeld = false;
            }
        } catch (Exception e) {
        }
    }
}
