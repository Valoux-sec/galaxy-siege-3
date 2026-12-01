package com.adobe.air;

import android.content.res.Configuration;
import android.graphics.ImageFormat;
import android.hardware.Camera;
import android.view.SurfaceHolder;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.util.Iterator;
import java.util.List;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AndroidCamera {
    private static final int CAMERA_POSITION_UNKNOWN = -1;
    private static final String LOG_TAG = "AndroidCamera";
    private long mClientId;
    private static Class<?> sCameraInfoClass = null;
    private static Method sMIDOpen = null;
    private static Method sMIDOpenWithCameraID = null;
    private static Method sMIDGetNumberOfCameras = null;
    private static Method sMIDGetCameraInfo = null;
    private static boolean sAreMultipleCamerasSupportedOnDevice = false;
    private static boolean sAreMultipleCamerasSupportedInitialized = false;
    private Camera mCamera = null;
    private int mCameraId = 0;
    private boolean mInitialized = false;
    private boolean mCallbacksRegistered = false;
    private boolean mPreviewSurfaceValid = true;
    private boolean mCapturing = false;
    private AndroidActivityWrapper.StateChangeCallback mActivityStateCB = null;
    private byte[] mCallbackBuffer = null;
    private byte[] mBuffer1 = null;
    private byte[] mBuffer2 = null;

    /* JADX INFO: Access modifiers changed from: private */
    public native void nativeOnCanOpenCamera(long j);

    /* JADX INFO: Access modifiers changed from: private */
    public native void nativeOnFrameCaptured(long j, byte[] bArr);

    /* JADX INFO: Access modifiers changed from: private */
    public native void nativeOnShouldCloseCamera(long j);

    public AndroidCamera(long clientId) {
        this.mClientId = 0L;
        this.mClientId = clientId;
        areMultipleCamerasSupportedOnDevice();
    }

    public static boolean areMultipleCamerasSupportedOnDevice() {
        if (sAreMultipleCamerasSupportedInitialized) {
            return sAreMultipleCamerasSupportedOnDevice;
        }
        sAreMultipleCamerasSupportedInitialized = true;
        try {
            sMIDOpenWithCameraID = Camera.class.getMethod("open", Integer.TYPE);
            sMIDGetNumberOfCameras = Camera.class.getDeclaredMethod("getNumberOfCameras", (Class[]) null);
            try {
                sCameraInfoClass = Class.forName("android.hardware.Camera$CameraInfo");
                sMIDGetCameraInfo = Camera.class.getMethod("getCameraInfo", Integer.TYPE, sCameraInfoClass);
                if (sMIDOpenWithCameraID != null && sMIDGetNumberOfCameras != null && sMIDGetCameraInfo != null) {
                    sAreMultipleCamerasSupportedOnDevice = true;
                }
                return sAreMultipleCamerasSupportedOnDevice;
            } catch (Exception e) {
                return false;
            }
        } catch (NoSuchMethodException e2) {
            return false;
        }
    }

    public boolean open(int cameraId) {
        if (this.mCamera != null) {
            return true;
        }
        SurfaceHolder holder = null;
        try {
            AndroidCameraView cameraPreview = AndroidActivityWrapper.GetAndroidActivityWrapper().getCameraView();
            holder = cameraPreview.getHolder();
            if (holder != null && holder.getSurface() != null) {
                if (sAreMultipleCamerasSupportedOnDevice) {
                    this.mCamera = (Camera) sMIDOpenWithCameraID.invoke(null, Integer.valueOf(cameraId));
                    this.mCameraId = cameraId;
                } else {
                    this.mCamera = Camera.open();
                    this.mCameraId = 0;
                }
                this.mCamera.setPreviewDisplay(holder);
            }
        } catch (Exception e) {
            if (this.mCamera != null) {
                this.mCamera.release();
                this.mCamera = null;
            }
        }
        if (this.mCamera == null) {
            return false;
        }
        holder.addCallback(new PreviewSurfaceCallback());
        return true;
    }

    public Camera getCamera() {
        return this.mCamera;
    }

    public int[] getSupportedFps() {
        int[] retval = new int[0];
        try {
            Camera.Parameters parameters = this.mCamera.getParameters();
            List<Integer> fpsVals = parameters.getSupportedPreviewFrameRates();
            retval = new int[fpsVals.size()];
            int i = 0;
            Iterator<Integer> it = fpsVals.iterator();
            while (true) {
                int i2 = i;
                if (!it.hasNext()) {
                    break;
                }
                Integer fps = it.next();
                i = i2 + 1;
                retval[i2] = fps.intValue();
            }
        } catch (Exception e) {
        }
        return retval;
    }

    public int getCameraPosition() {
        int position = -1;
        if (sAreMultipleCamerasSupportedOnDevice) {
            Object cameraInfo = null;
            Field field = null;
            if (sCameraInfoClass != null) {
                try {
                    cameraInfo = sCameraInfoClass.newInstance();
                } catch (Exception e) {
                    return -1;
                }
            }
            try {
                sMIDGetCameraInfo.invoke(this.mCamera, Integer.valueOf(this.mCameraId), cameraInfo);
                if (cameraInfo != null) {
                    try {
                        field = cameraInfo.getClass().getField("facing");
                    } catch (Exception e2) {
                        return -1;
                    }
                }
                try {
                    position = field.getInt(cameraInfo);
                } catch (Exception e3) {
                    return -1;
                }
            } catch (Exception e4) {
                return -1;
            }
        }
        return position;
    }

    public static int getNumberOfCameras() {
        if (areMultipleCamerasSupportedOnDevice()) {
            try {
                return ((Integer) sMIDGetNumberOfCameras.invoke(null, (Object[]) null)).intValue();
            } catch (Exception e) {
            }
        }
        return 1;
    }

    public int[] getSupportedFormats() {
        int[] retval = new int[0];
        try {
            Camera.Parameters parameters = this.mCamera.getParameters();
            List<Integer> formatVals = parameters.getSupportedPreviewFormats();
            retval = new int[formatVals.size()];
            int i = 0;
            Iterator<Integer> it = formatVals.iterator();
            while (true) {
                int i2 = i;
                if (!it.hasNext()) {
                    break;
                }
                Integer format = it.next();
                i = i2 + 1;
                retval[i2] = format.intValue();
            }
        } catch (Exception e) {
        }
        return retval;
    }

    public int[] getSupportedVideoSizes() {
        int[] retval = new int[0];
        try {
            Camera.Parameters parameters = this.mCamera.getParameters();
            List<Camera.Size> sizes = parameters.getSupportedPreviewSizes();
            retval = new int[sizes.size() * 2];
            int i = 0;
            for (Camera.Size size : sizes) {
                int i2 = i + 1;
                retval[i] = size.width;
                i = i2 + 1;
                retval[i2] = size.height;
            }
        } catch (Exception e) {
        }
        return retval;
    }

    public int getCaptureWidth() {
        try {
            Camera.Parameters params = this.mCamera.getParameters();
            Camera.Size size = params.getPreviewSize();
            int width = size.width;
            return width;
        } catch (Exception e) {
            return 0;
        }
    }

    public int getCaptureHeight() {
        try {
            Camera.Parameters params = this.mCamera.getParameters();
            Camera.Size size = params.getPreviewSize();
            int height = size.height;
            return height;
        } catch (Exception e) {
            return 0;
        }
    }

    public int getCaptureFormat() {
        try {
            Camera.Parameters params = this.mCamera.getParameters();
            int format = params.getPreviewFormat();
            return format;
        } catch (Exception e) {
            return 0;
        }
    }

    public boolean setContinuousFocusMode() {
        if (this.mCamera == null) {
            return false;
        }
        boolean retval = false;
        try {
            Camera.Parameters params = this.mCamera.getParameters();
            List<String> modes = params.getSupportedFocusModes();
            if (modes.contains("continuous-video")) {
                params.setFocusMode("continuous-video");
                this.mCamera.setParameters(params);
                retval = true;
            } else if (modes.contains("edof")) {
                params.setFocusMode("edof");
                this.mCamera.setParameters(params);
                retval = true;
            }
            return retval;
        } catch (Exception e) {
            return false;
        }
    }

    public boolean autoFocus() {
        if (this.mCamera == null || !this.mCapturing) {
            return false;
        }
        try {
            Camera.Parameters params = this.mCamera.getParameters();
            String focusMode = params.getFocusMode();
            if (focusMode == "fixed" || focusMode == "infinity" || focusMode == "continuous-video") {
                return false;
            }
            this.mCamera.autoFocus(null);
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    public boolean startCapture(int wd, int ht, int fps, int preferredFormat) {
        if (this.mCamera == null) {
            return false;
        }
        boolean retval = false;
        try {
            Camera.Parameters parameters = this.mCamera.getParameters();
            parameters.setPreviewSize(wd, ht);
            parameters.setPreviewFrameRate(fps);
            parameters.setPreviewFormat(preferredFormat);
            this.mCamera.setParameters(parameters);
            this.mCamera.setPreviewCallbackWithBuffer(new Camera.PreviewCallback() { // from class: com.adobe.air.AndroidCamera.1
                @Override // android.hardware.Camera.PreviewCallback
                public void onPreviewFrame(byte[] data, Camera camera) {
                    try {
                        if (AndroidCamera.this.mClientId != 0 && AndroidCamera.this.mCallbacksRegistered) {
                            AndroidCamera.this.nativeOnFrameCaptured(AndroidCamera.this.mClientId, data);
                        }
                        if (AndroidCamera.this.mCallbackBuffer == AndroidCamera.this.mBuffer1) {
                            AndroidCamera.this.mCallbackBuffer = AndroidCamera.this.mBuffer2;
                        } else {
                            AndroidCamera.this.mCallbackBuffer = AndroidCamera.this.mBuffer1;
                        }
                        AndroidCamera.this.mCamera.addCallbackBuffer(AndroidCamera.this.mCallbackBuffer);
                    } catch (Exception e) {
                    }
                }
            });
            this.mCamera.startPreview();
            Camera.Parameters parameters2 = this.mCamera.getParameters();
            int bufferSize = parameters2.getPreviewSize().width * parameters2.getPreviewSize().height * ImageFormat.getBitsPerPixel(parameters2.getPreviewFormat());
            this.mBuffer1 = new byte[bufferSize];
            this.mBuffer2 = new byte[bufferSize];
            this.mCallbackBuffer = this.mBuffer1;
            this.mCamera.addCallbackBuffer(this.mCallbackBuffer);
            retval = true;
            this.mCapturing = true;
            return true;
        } catch (Exception e) {
            return retval;
        }
    }

    public void stopCapture() {
        if (this.mCamera != null) {
            this.mCamera.setPreviewCallback(null);
            this.mCamera.stopPreview();
            this.mCallbackBuffer = null;
            this.mBuffer1 = null;
            this.mBuffer2 = null;
        }
        this.mCapturing = false;
    }

    public void close() {
        if (this.mCamera != null) {
            stopCapture();
            this.mCamera.release();
            this.mCamera = null;
        }
    }

    public void registerCallbacks(boolean register) {
        this.mCallbacksRegistered = register;
        if (register) {
            if (this.mActivityStateCB == null) {
                this.mActivityStateCB = new AndroidActivityWrapper.StateChangeCallback() { // from class: com.adobe.air.AndroidCamera.2
                    @Override // com.adobe.air.AndroidActivityWrapper.StateChangeCallback
                    public void onActivityStateChanged(AndroidActivityWrapper.ActivityState state) {
                        if (AndroidCamera.this.mClientId != 0 && AndroidCamera.this.mCallbacksRegistered) {
                            if (state == AndroidActivityWrapper.ActivityState.RESUMED && AndroidCamera.this.mPreviewSurfaceValid) {
                                AndroidCamera.this.nativeOnCanOpenCamera(AndroidCamera.this.mClientId);
                            } else if (state == AndroidActivityWrapper.ActivityState.PAUSED) {
                                AndroidCamera.this.nativeOnShouldCloseCamera(AndroidCamera.this.mClientId);
                            }
                        }
                    }

                    @Override // com.adobe.air.AndroidActivityWrapper.StateChangeCallback
                    public void onConfigurationChanged(Configuration config) {
                    }
                };
            }
            AndroidActivityWrapper.GetAndroidActivityWrapper().addActivityStateChangeListner(this.mActivityStateCB);
        } else {
            if (this.mActivityStateCB != null) {
                AndroidActivityWrapper.GetAndroidActivityWrapper().removeActivityStateChangeListner(this.mActivityStateCB);
            }
            this.mActivityStateCB = null;
        }
    }

    class PreviewSurfaceCallback implements SurfaceHolder.Callback {
        PreviewSurfaceCallback() {
        }

        @Override // android.view.SurfaceHolder.Callback
        public void surfaceChanged(SurfaceHolder holder, int format, int width, int height) {
        }

        @Override // android.view.SurfaceHolder.Callback
        public void surfaceCreated(SurfaceHolder holder) {
            AndroidCamera.this.mPreviewSurfaceValid = true;
            if (AndroidCamera.this.mClientId != 0 && AndroidCamera.this.mCallbacksRegistered) {
                AndroidCamera.this.nativeOnCanOpenCamera(AndroidCamera.this.mClientId);
            }
        }

        @Override // android.view.SurfaceHolder.Callback
        public void surfaceDestroyed(SurfaceHolder holder) {
            AndroidCamera.this.mPreviewSurfaceValid = false;
            if (AndroidCamera.this.mClientId != 0 && AndroidCamera.this.mCallbacksRegistered) {
                AndroidCamera.this.nativeOnShouldCloseCamera(AndroidCamera.this.mClientId);
            }
        }
    }
}
