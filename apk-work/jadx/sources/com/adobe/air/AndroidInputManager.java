package com.adobe.air;

import android.content.Context;
import android.content.res.Configuration;
import android.hardware.input.InputManager;
import android.util.SparseArray;
import android.view.InputDevice;
import android.view.KeyEvent;
import android.view.MotionEvent;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AndroidInputManager implements InputManager.InputDeviceListener, AndroidActivityWrapper.StateChangeCallback, AndroidActivityWrapper.InputEventCallback {
    private static AndroidInputManager sAndroidInputManager = null;
    private Context mContext;
    private SparseArray<AndroidInputDevice> mInputDevices;
    private InputManager mInputManager;
    private long mInternalReference = 0;
    private boolean mListening = false;

    private native void OnDeviceAdded(long j, AndroidInputDevice androidInputDevice, String str);

    private native void OnDeviceRemoved(long j, String str);

    public static boolean isSupported() {
        try {
            return Class.forName("android.hardware.input.InputManager") != null;
        } catch (Exception e) {
            return false;
        }
    }

    public static AndroidInputManager GetAndroidInputManager(Context c2) {
        if (isSupported() && sAndroidInputManager == null) {
            sAndroidInputManager = new AndroidInputManager(c2);
        }
        return sAndroidInputManager;
    }

    private AndroidInputManager(Context c2) {
        this.mContext = null;
        this.mInputManager = null;
        this.mInputDevices = null;
        this.mContext = c2;
        if (this.mContext != null) {
            this.mInputManager = (InputManager) this.mContext.getSystemService("input");
        }
        AndroidActivityWrapper actWrapper = AndroidActivityWrapper.GetAndroidActivityWrapper();
        if (actWrapper != null) {
            actWrapper.addActivityStateChangeListner(this);
            actWrapper.addInputEventListner(this);
        }
        this.mInputDevices = new SparseArray<>();
    }

    public AndroidInputDevice getInputDevice(int deviceId) {
        return this.mInputDevices.get(deviceId);
    }

    public void setInternalReference(long objRef) {
        this.mInternalReference = objRef;
    }

    /* JADX WARN: Code duplicated, block: B:11:0x001a  */
    public void listenForInputDevice(boolean start) {
        if (this.mInputManager != null) {
            if (!start) {
                if (!start) {
                    this.mInputManager.unregisterInputDeviceListener(this);
                    this.mListening = false;
                }
            } else {
                try {
                    if (!this.mListening) {
                        this.mInputManager.registerInputDeviceListener(this, null);
                        addRemoveExistingInputDevices();
                        this.mListening = true;
                    } else if (!start && this.mListening) {
                        this.mInputManager.unregisterInputDeviceListener(this);
                        this.mListening = false;
                    }
                } catch (Exception e) {
                }
            }
        }
    }

    private void addRemoveExistingInputDevices() {
        int size = this.mInputDevices.size();
        for (int index = 0; index < size; index++) {
            int[] deviceIds = this.mInputManager.getInputDeviceIds();
            int num = 0;
            while (num < deviceIds.length && this.mInputDevices.keyAt(index) != deviceIds[num]) {
                num++;
            }
            if (num == deviceIds.length) {
                AndroidInputDevice device = this.mInputDevices.valueAt(index);
                OnDeviceRemoved(this.mInternalReference, device.getUniqueId());
                this.mInputDevices.delete(this.mInputDevices.keyAt(index));
            }
        }
        for (int i : this.mInputManager.getInputDeviceIds()) {
            onInputDeviceAdded(i);
        }
    }

    @Override // android.hardware.input.InputManager.InputDeviceListener
    public void onInputDeviceAdded(int deviceId) {
        if (this.mInputDevices.get(deviceId) == null) {
            InputDevice inputDevice = this.mInputManager.getInputDevice(deviceId);
            if (!inputDevice.isVirtual() && (inputDevice.getSources() & 16) != 0 && (inputDevice.getSources() & 1) != 0) {
                AndroidInputDevice device = new AndroidInputDevice(inputDevice);
                this.mInputDevices.put(deviceId, device);
                OnDeviceAdded(this.mInternalReference, device, device.getUniqueId());
            }
        }
    }

    @Override // android.hardware.input.InputManager.InputDeviceListener
    public void onInputDeviceRemoved(int deviceId) {
        AndroidInputDevice device = this.mInputDevices.get(deviceId);
        if (device != null) {
            OnDeviceRemoved(this.mInternalReference, device.getUniqueId());
            this.mInputDevices.delete(deviceId);
        }
    }

    @Override // android.hardware.input.InputManager.InputDeviceListener
    public void onInputDeviceChanged(int deviceId) {
        onInputDeviceRemoved(deviceId);
        onInputDeviceAdded(deviceId);
    }

    @Override // com.adobe.air.AndroidActivityWrapper.InputEventCallback
    public boolean onKeyEvent(KeyEvent event) {
        AndroidInputDevice device = this.mInputDevices.get(event.getDeviceId());
        if (device != null) {
            return device.onKeyEvent(event);
        }
        return false;
    }

    @Override // com.adobe.air.AndroidActivityWrapper.InputEventCallback
    public boolean onGenericMotionEvent(MotionEvent event) {
        AndroidInputDevice device;
        if ((event.getSource() & 16) == 0 || event.getAction() != 2 || (device = this.mInputDevices.get(event.getDeviceId())) == null) {
            return false;
        }
        return device.onGenericMotionEvent(event);
    }

    @Override // com.adobe.air.AndroidActivityWrapper.StateChangeCallback
    public void onActivityStateChanged(AndroidActivityWrapper.ActivityState state) {
        if (state == AndroidActivityWrapper.ActivityState.RESUMED) {
            listenForInputDevice(true);
        } else if (state == AndroidActivityWrapper.ActivityState.PAUSED) {
            listenForInputDevice(false);
        }
    }

    @Override // com.adobe.air.AndroidActivityWrapper.StateChangeCallback
    public void onConfigurationChanged(Configuration config) {
    }
}
