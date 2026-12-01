package com.adobe.air;

import android.view.InputDevice;
import android.view.KeyCharacterMap;
import android.view.KeyEvent;
import android.view.MotionEvent;
import java.util.ArrayList;
import java.util.List;

/* JADX INFO: compiled from: AndroidInputManager.java */
/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
class AndroidInputDevice {
    private InputDevice mDevice;
    private List<AndroidInputControl> mInputControls;
    private int mNumControls = 0;

    public AndroidInputDevice(InputDevice device) {
        this.mDevice = null;
        this.mInputControls = null;
        this.mDevice = device;
        this.mInputControls = new ArrayList();
        List<InputDevice.MotionRange> ranges = device.getMotionRanges();
        for (InputDevice.MotionRange range : ranges) {
            if ((range.getSource() & 16) != 0) {
                AndroidInputControl inputControl = new AndroidInputControl(ControlType.AXIS, range.getAxis(), range.getMin(), range.getMax());
                this.mInputControls.add(inputControl);
                this.mNumControls++;
            }
        }
        for (int index = 0; index < KeyEvent.getMaxKeyCode(); index++) {
            if (KeyCharacterMap.deviceHasKey(index) && isGameKey(index)) {
                AndroidInputControl inputControl2 = new AndroidInputControl(ControlType.BUTTON, index, 0.0f, 1.0f);
                this.mInputControls.add(inputControl2);
                this.mNumControls++;
            }
        }
    }

    public String getName() {
        return this.mDevice.getName();
    }

    public String getUniqueId() {
        return this.mDevice.getDescriptor();
    }

    public int getNumControls() {
        return this.mNumControls;
    }

    public AndroidInputControl getInputControl(int index) {
        return this.mInputControls.get(index);
    }

    private static boolean isGameKey(int keyCode) {
        switch (keyCode) {
            case 19:
            case 20:
            case 21:
            case 22:
            case 23:
                return true;
            default:
                return KeyEvent.isGamepadButton(keyCode);
        }
    }

    public boolean onKeyEvent(KeyEvent event) {
        for (int i = 0; i < this.mInputControls.size(); i++) {
            AndroidInputControl inputControl = this.mInputControls.get(i);
            if (inputControl.getType() == ControlType.BUTTON.ordinal() && inputControl.getCode() == event.getKeyCode()) {
                switch (event.getAction()) {
                    case 0:
                        inputControl.setData(1.0f);
                        return true;
                    case 1:
                        inputControl.setData(0.0f);
                        return true;
                }
            }
        }
        return false;
    }

    public boolean onGenericMotionEvent(MotionEvent event) {
        for (int i = 0; i < this.mInputControls.size(); i++) {
            AndroidInputControl inputControl = this.mInputControls.get(i);
            if (inputControl.getType() == ControlType.AXIS.ordinal()) {
                float value = event.getAxisValue(inputControl.getCode());
                inputControl.setData(value);
            }
        }
        return true;
    }
}
