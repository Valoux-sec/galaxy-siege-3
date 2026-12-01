package com.adobe.air;

import android.app.Activity;
import android.content.pm.ActivityInfo;
import android.content.pm.PackageManager;
import android.content.res.Configuration;
import android.os.Build;
import android.os.Bundle;
import android.provider.Settings;
import android.view.Display;
import android.view.OrientationEventListener;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
class OrientationManager {
    private static final float AIR_NAMESPACE_VERSION_3_3 = 3.3f;
    private static final float AIR_NAMESPACE_VERSION_3_8 = 3.8f;
    private static final String LOG_TAG = "OrientationManager";
    private static OrientationManager sMgr = null;
    public int mAfterOrientation;
    public int mBeforeOrientation;
    private float mNamespaceVersion;
    private OrientationEventListener mOrientationEventListner;
    private boolean mFirstCreate = true;
    private int mOrientation = EOrientation.DEFAULT.ordinal();
    private int mDeviceOrientation = EOrientation.UNKNOWN.ordinal();
    private int mOldDeviceOrientation = EOrientation.UNKNOWN.ordinal();
    private int mFinalOrientation = EOrientation.UNKNOWN.ordinal();
    private int mDeviceDefault = EDefault.PORTRAIT.ordinal();
    private boolean mAutoOrients = false;
    private boolean mSetOrientation = false;
    private int mHardKeyboardHidden = 2;
    private Activity m_activity = null;
    private AIRWindowSurfaceView mView = null;
    private int mOsDefaultOrientation = 1;
    private int mOsRotatedRightOrientation = 0;
    private int mOsRotatedLeftOrientation = 8;
    private int mOsReversedOrientation = 9;
    public boolean mDispatchOrientationChangePending = false;
    private int mRequestedAspectRatio = -1;

    public enum EAspectRatio {
        UNKNOWN,
        PORTRAIT,
        LANDSCAPE
    }

    public enum EDefault {
        PORTRAIT,
        LANDSCAPE
    }

    public enum EOrientation {
        UNKNOWN,
        DEFAULT,
        ROTATED_LEFT,
        ROTATED_RIGHT,
        UPSIDE_DOWN
    }

    public native void nativeOrientationChanged(int i, int i2);

    public native boolean nativeOrientationChanging(int i, int i2);

    private OrientationManager() {
    }

    public static OrientationManager getOrientationManager() {
        if (sMgr == null) {
            sMgr = new OrientationManager();
        }
        return sMgr;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public boolean isReOrientingAllowed() {
        boolean bReorientingAllowed = false;
        if (this.mNamespaceVersion >= AIR_NAMESPACE_VERSION_3_3) {
            if (!this.mAutoOrients) {
                return false;
            }
            if (this.mRequestedAspectRatio != -1) {
                if (this.mFirstCreate) {
                    bReorientingAllowed = true;
                }
                if (this.mRequestedAspectRatio == this.mOsDefaultOrientation) {
                    if (this.mDeviceOrientation == EOrientation.DEFAULT.ordinal() || this.mDeviceOrientation == EOrientation.UPSIDE_DOWN.ordinal()) {
                        return true;
                    }
                    return bReorientingAllowed;
                }
                if (this.mDeviceOrientation == EOrientation.ROTATED_LEFT.ordinal() || this.mDeviceOrientation == EOrientation.ROTATED_RIGHT.ordinal()) {
                    return true;
                }
                return bReorientingAllowed;
            }
            return true;
        }
        return true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public boolean setSensorBasedOrientation() {
        int i = this.mOrientation;
        boolean bAspectRatioSet = this.mRequestedAspectRatio != -1;
        if (!this.mAutoOrients) {
            return false;
        }
        if (this.mSetOrientation && this.mNamespaceVersion >= AIR_NAMESPACE_VERSION_3_3) {
            this.mSetOrientation = false;
        }
        if (bAspectRatioSet && this.mNamespaceVersion >= AIR_NAMESPACE_VERSION_3_3) {
            if (this.mRequestedAspectRatio == this.mOsDefaultOrientation) {
                if (this.mDeviceOrientation == EOrientation.DEFAULT.ordinal()) {
                    this.m_activity.setRequestedOrientation(this.mRequestedAspectRatio);
                    return true;
                }
                if (this.mDeviceOrientation != EOrientation.UPSIDE_DOWN.ordinal()) {
                    return false;
                }
                this.m_activity.setRequestedOrientation(this.mOsReversedOrientation);
                return true;
            }
            int orientation = this.mOsDefaultOrientation == 1 ? EOrientation.ROTATED_LEFT.ordinal() : EOrientation.ROTATED_RIGHT.ordinal();
            if (this.mDeviceOrientation == orientation) {
                this.m_activity.setRequestedOrientation(this.mRequestedAspectRatio);
                return true;
            }
            if (this.mOsDefaultOrientation == 1) {
                this.m_activity.setRequestedOrientation(8);
                return true;
            }
            this.m_activity.setRequestedOrientation(9);
            return true;
        }
        this.m_activity.setRequestedOrientation(2);
        return true;
    }

    public void onActivityCreated(Activity act, AIRWindowSurfaceView view) {
        this.m_activity = act;
        this.mView = view;
        this.mHardKeyboardHidden = this.m_activity.getResources().getConfiguration().hardKeyboardHidden;
        if (this.mFirstCreate) {
            setDeviceDefault();
            setOrientationParamsFromMetaData();
        }
        this.mOrientationEventListner = new OrientationEventListener(this.m_activity.getApplicationContext(), 3) { // from class: com.adobe.air.OrientationManager.1
            @Override // android.view.OrientationEventListener
            public void onOrientationChanged(int orientation) {
                int preferredDisplayOrientation = EOrientation.UNKNOWN.ordinal();
                if (orientation == -1) {
                    OrientationManager.this.mDeviceOrientation = EOrientation.UNKNOWN.ordinal();
                    preferredDisplayOrientation = EOrientation.UNKNOWN.ordinal();
                } else if (orientation >= 45 && orientation < 135) {
                    OrientationManager.this.mDeviceOrientation = EOrientation.ROTATED_RIGHT.ordinal();
                    preferredDisplayOrientation = EOrientation.ROTATED_LEFT.ordinal();
                } else if (orientation >= 135 && orientation < 225) {
                    OrientationManager.this.mDeviceOrientation = EOrientation.UPSIDE_DOWN.ordinal();
                    preferredDisplayOrientation = EOrientation.UPSIDE_DOWN.ordinal();
                } else if (orientation >= 225 && orientation < 315) {
                    OrientationManager.this.mDeviceOrientation = EOrientation.ROTATED_LEFT.ordinal();
                    preferredDisplayOrientation = EOrientation.ROTATED_RIGHT.ordinal();
                } else if ((orientation >= 0 && orientation < 45) || (orientation >= 315 && orientation < 360)) {
                    OrientationManager.this.mDeviceOrientation = EOrientation.DEFAULT.ordinal();
                    preferredDisplayOrientation = EOrientation.DEFAULT.ordinal();
                }
                if (!AndroidActivityWrapper.GetAndroidActivityWrapper().isApplicationLaunched() || !OrientationManager.this.mAutoOrients || OrientationManager.this.mOldDeviceOrientation == OrientationManager.this.mDeviceOrientation || preferredDisplayOrientation == EOrientation.UNKNOWN.ordinal() || OrientationManager.this.mOrientation == preferredDisplayOrientation) {
                    if (OrientationManager.this.mAutoOrients && OrientationManager.this.mSetOrientation && OrientationManager.this.mOldDeviceOrientation != OrientationManager.this.mDeviceOrientation && OrientationManager.this.mOldDeviceOrientation != EOrientation.UNKNOWN.ordinal() && OrientationManager.this.mDeviceOrientation != EOrientation.UNKNOWN.ordinal() && OrientationManager.this.mNamespaceVersion < OrientationManager.AIR_NAMESPACE_VERSION_3_3) {
                        if (OrientationManager.this.m_activity != null) {
                            OrientationManager.this.m_activity.setRequestedOrientation(2);
                        }
                        OrientationManager.this.mSetOrientation = false;
                    }
                } else {
                    int accelRotation = Settings.System.getInt(OrientationManager.this.m_activity.getContentResolver(), "accelerometer_rotation", 0);
                    if (OrientationManager.this.m_activity != null && accelRotation != 0 && OrientationManager.this.isReOrientingAllowed()) {
                        boolean eventCancelled = OrientationManager.this.nativeOrientationChanging(OrientationManager.this.mOrientation, preferredDisplayOrientation);
                        if (eventCancelled) {
                            OrientationManager.this.setNearestOrientation(OrientationManager.this.mOrientation);
                        } else {
                            boolean orientationChanged = OrientationManager.this.setSensorBasedOrientation();
                            if (orientationChanged) {
                                OrientationManager.this.nativeOrientationChanged(OrientationManager.this.mOrientation, preferredDisplayOrientation);
                                OrientationManager.this.mOrientation = preferredDisplayOrientation;
                            }
                        }
                        OrientationManager.this.mFinalOrientation = OrientationManager.this.mOrientation;
                    }
                }
                OrientationManager.this.mOldDeviceOrientation = OrientationManager.this.mDeviceOrientation;
            }
        };
        AndroidActivityWrapper actWrapper = AndroidActivityWrapper.GetAndroidActivityWrapper();
        if (actWrapper.isScreenOn() && !actWrapper.isScreenLocked()) {
            if (!this.mFirstCreate) {
                applyLastOrientation();
            }
            this.mOrientation = getCurrentOrientation();
        }
        this.mFirstCreate = false;
    }

    public void onActivityDestroyed() {
        this.m_activity = null;
    }

    public void onActivityResumed() {
        enableEventListener(true);
    }

    public void onActivityPaused() {
        enableEventListener(false);
    }

    public void enableEventListener(boolean enable) {
        if (enable) {
            this.mOrientationEventListner.enable();
        } else {
            this.mOrientationEventListner.disable();
        }
    }

    public void onConfigurationChanged(Configuration newConfig) {
        this.mAfterOrientation = getCurrentOrientation();
        this.mBeforeOrientation = this.mOrientation;
        if (this.mHardKeyboardHidden != newConfig.hardKeyboardHidden) {
            this.mHardKeyboardHidden = newConfig.hardKeyboardHidden;
            if (this.mAutoOrients && this.mSetOrientation) {
                if (this.m_activity != null) {
                    this.m_activity.setRequestedOrientation(2);
                }
                this.mSetOrientation = false;
            }
        }
        if (this.mBeforeOrientation != this.mAfterOrientation) {
            if (this.mFinalOrientation == EOrientation.UNKNOWN.ordinal() || this.mAfterOrientation == this.mFinalOrientation) {
                this.mFinalOrientation = EOrientation.UNKNOWN.ordinal();
                this.mOrientation = this.mAfterOrientation;
                if (AndroidActivityWrapper.GetAndroidActivityWrapper().isApplicationLaunched()) {
                    if (this.mView.getVisibleBoundHeight() == this.mView.getVisibleBoundWidth()) {
                        nativeOrientationChanged(this.mBeforeOrientation, this.mAfterOrientation);
                        this.mDispatchOrientationChangePending = false;
                    } else {
                        this.mDispatchOrientationChangePending = true;
                    }
                }
            }
        }
    }

    public int getOrientation() {
        this.mOrientation = getCurrentOrientation();
        return this.mOrientation;
    }

    public int getDeviceOrientation() {
        if (this.mHardKeyboardHidden == 1) {
            if (this.mOsDefaultOrientation == 1) {
                return EOrientation.ROTATED_LEFT.ordinal();
            }
            return EOrientation.DEFAULT.ordinal();
        }
        return this.mDeviceOrientation;
    }

    public void setOrientation(int orientation) {
        int beforeOrientation = this.mOrientation;
        if (Build.VERSION.SDK_INT > 8) {
            setNearestOrientation(orientation);
            this.mSetOrientation = true;
            this.mOrientation = getCurrentOrientation();
        } else if (orientation == EOrientation.DEFAULT.ordinal()) {
            if (this.m_activity != null) {
                if (this.mOsDefaultOrientation == 1) {
                    this.m_activity.setRequestedOrientation(1);
                } else {
                    this.m_activity.setRequestedOrientation(0);
                }
                this.mSetOrientation = true;
            }
        } else if (orientation == EOrientation.ROTATED_RIGHT.ordinal()) {
            if (this.m_activity != null && this.mOsDefaultOrientation == 1) {
                this.m_activity.setRequestedOrientation(0);
                this.mSetOrientation = true;
            }
        } else if (orientation == EOrientation.ROTATED_LEFT.ordinal() && this.m_activity != null && this.mOsDefaultOrientation == 0) {
            this.m_activity.setRequestedOrientation(1);
            this.mSetOrientation = true;
        }
        int afterOrientation = getCurrentOrientation();
        if (this.mNamespaceVersion >= AIR_NAMESPACE_VERSION_3_8 && afterOrientation != beforeOrientation) {
            nativeOrientationChanged(beforeOrientation, afterOrientation);
        }
    }

    public void setNearestOrientation(int orientation) {
        if (this.m_activity != null) {
            if (orientation == EOrientation.DEFAULT.ordinal()) {
                this.m_activity.setRequestedOrientation(this.mOsDefaultOrientation);
                return;
            }
            if (orientation == EOrientation.ROTATED_LEFT.ordinal()) {
                this.m_activity.setRequestedOrientation(this.mOsRotatedLeftOrientation);
            } else if (orientation == EOrientation.ROTATED_RIGHT.ordinal()) {
                this.m_activity.setRequestedOrientation(this.mOsRotatedRightOrientation);
            } else if (orientation == EOrientation.UPSIDE_DOWN.ordinal()) {
                this.m_activity.setRequestedOrientation(this.mOsReversedOrientation);
            }
        }
    }

    public void setAspectRatio(int aspectRatio) {
        if (this.m_activity != null) {
            if (this.mNamespaceVersion < AIR_NAMESPACE_VERSION_3_3) {
                this.mSetOrientation = true;
            }
            if (aspectRatio == EAspectRatio.PORTRAIT.ordinal()) {
                this.m_activity.setRequestedOrientation(1);
                this.mRequestedAspectRatio = 1;
            } else if (aspectRatio == EAspectRatio.LANDSCAPE.ordinal()) {
                this.m_activity.setRequestedOrientation(0);
                this.mRequestedAspectRatio = 0;
            } else {
                this.mRequestedAspectRatio = -1;
                if (this.mAutoOrients) {
                    this.m_activity.setRequestedOrientation(2);
                }
            }
            this.mOrientation = getCurrentOrientation();
        }
    }

    public void setAutoOrients(boolean autoOrients) {
        if (this.m_activity != null) {
            this.mAutoOrients = autoOrients;
            if (!this.mAutoOrients) {
                this.m_activity.setRequestedOrientation(5);
            } else if (this.mNamespaceVersion < AIR_NAMESPACE_VERSION_3_3 || this.mRequestedAspectRatio == -1) {
                this.m_activity.setRequestedOrientation(2);
            }
        }
    }

    public boolean getAutoOrients() {
        return this.mAutoOrients;
    }

    public int[] getSupportedOrientations() {
        if (Build.VERSION.SDK_INT <= 8) {
            int[] supportedOrientations = new int[2];
            if (this.mOsDefaultOrientation == 1) {
                supportedOrientations[0] = EOrientation.DEFAULT.ordinal();
                supportedOrientations[1] = EOrientation.ROTATED_RIGHT.ordinal();
                return supportedOrientations;
            }
            supportedOrientations[0] = EOrientation.DEFAULT.ordinal();
            supportedOrientations[1] = EOrientation.ROTATED_LEFT.ordinal();
            return supportedOrientations;
        }
        return new int[]{EOrientation.DEFAULT.ordinal(), EOrientation.ROTATED_LEFT.ordinal(), EOrientation.ROTATED_RIGHT.ordinal(), EOrientation.UPSIDE_DOWN.ordinal()};
    }

    private int getCurrentOrientation() {
        int currentOrientation = EOrientation.DEFAULT.ordinal();
        if (this.m_activity == null) {
            return currentOrientation;
        }
        int orientation = this.m_activity.getWindowManager().getDefaultDisplay().getRotation();
        if (orientation == 0) {
            currentOrientation = EOrientation.DEFAULT.ordinal();
        } else if (orientation == 1) {
            currentOrientation = EOrientation.ROTATED_RIGHT.ordinal();
        } else if (orientation == 2) {
            currentOrientation = EOrientation.UPSIDE_DOWN.ordinal();
        } else if (orientation == 3) {
            currentOrientation = EOrientation.ROTATED_LEFT.ordinal();
        }
        return currentOrientation;
    }

    private void setDeviceDefault() {
        Display display = this.m_activity.getWindow().getWindowManager().getDefaultDisplay();
        int rotation = display.getRotation();
        int height = display.getHeight();
        int width = display.getWidth();
        boolean currentlyPortrait = height >= width;
        boolean atDefaultAspectRatio = rotation == 0 || rotation == 2;
        if ((currentlyPortrait && atDefaultAspectRatio) || (!currentlyPortrait && !atDefaultAspectRatio)) {
            this.mOsDefaultOrientation = 1;
            this.mOsRotatedRightOrientation = 0;
            if (Build.VERSION.SDK_INT <= 8) {
                this.mOsRotatedLeftOrientation = this.mOsRotatedRightOrientation;
                this.mOsReversedOrientation = this.mOsDefaultOrientation;
                return;
            } else {
                this.mOsRotatedLeftOrientation = 8;
                this.mOsReversedOrientation = 9;
                return;
            }
        }
        this.mOsDefaultOrientation = 0;
        this.mOsRotatedLeftOrientation = 1;
        if (Build.VERSION.SDK_INT <= 8) {
            this.mOsRotatedRightOrientation = this.mOsRotatedLeftOrientation;
            this.mOsReversedOrientation = this.mOsDefaultOrientation;
        } else {
            this.mOsRotatedRightOrientation = 9;
            this.mOsReversedOrientation = 8;
        }
    }

    private void setOrientationParamsFromMetaData() {
        try {
            ActivityInfo actInfo = this.m_activity.getPackageManager().getActivityInfo(this.m_activity.getComponentName(), 128);
            Bundle bundle = actInfo.metaData;
            if (bundle != null) {
                Boolean autoOrients = (Boolean) bundle.get("autoOrients");
                String aspectRatio = (String) bundle.get("aspectRatio");
                this.mNamespaceVersion = bundle.getFloat("namespaceVersion");
                if (aspectRatio != null) {
                    if (aspectRatio.equals("portrait")) {
                        setAspectRatio(EAspectRatio.PORTRAIT.ordinal());
                    } else if (aspectRatio.equals("landscape")) {
                        setAspectRatio(EAspectRatio.LANDSCAPE.ordinal());
                    }
                }
                if (autoOrients != null && autoOrients.booleanValue()) {
                    setAutoOrients(true);
                    return;
                }
                if (this.mNamespaceVersion >= AIR_NAMESPACE_VERSION_3_8 && (aspectRatio == null || aspectRatio.equals("any"))) {
                    setAutoOrients(false);
                } else if (this.mNamespaceVersion <= AIR_NAMESPACE_VERSION_3_8 && aspectRatio == null) {
                    setAutoOrients(false);
                }
            }
        } catch (PackageManager.NameNotFoundException e) {
        }
    }

    private void applyLastOrientation() {
        if (!this.mAutoOrients) {
            if (this.mSetOrientation || (this.mNamespaceVersion >= AIR_NAMESPACE_VERSION_3_3 && this.mRequestedAspectRatio != -1)) {
                setOrientation(this.mOrientation);
                return;
            } else {
                setAutoOrients(this.mAutoOrients);
                return;
            }
        }
        if (!this.mSetOrientation || this.mOldDeviceOrientation != this.mDeviceOrientation || this.mNamespaceVersion < AIR_NAMESPACE_VERSION_3_3) {
            setAutoOrients(this.mAutoOrients);
            this.mAfterOrientation = getCurrentOrientation();
            this.mBeforeOrientation = this.mOrientation;
            if (this.mBeforeOrientation != this.mAfterOrientation) {
                boolean eventCancelled = false;
                if (AndroidActivityWrapper.GetAndroidActivityWrapper().isApplicationLaunched()) {
                    eventCancelled = nativeOrientationChanging(this.mBeforeOrientation, this.mAfterOrientation);
                }
                if (eventCancelled) {
                    setNearestOrientation(this.mBeforeOrientation);
                    return;
                }
                this.mOrientation = this.mAfterOrientation;
                if (AndroidActivityWrapper.GetAndroidActivityWrapper().isApplicationLaunched()) {
                    if (this.mView.getVisibleBoundHeight() == this.mView.getVisibleBoundWidth()) {
                        nativeOrientationChanged(this.mBeforeOrientation, this.mAfterOrientation);
                        this.mDispatchOrientationChangePending = false;
                    } else {
                        this.mDispatchOrientationChangePending = true;
                    }
                }
            }
        }
    }
}
