package com.adobe.air.wand;

import android.app.Activity;
import android.content.res.Configuration;
import android.graphics.Bitmap;
import android.os.Vibrator;
import android.view.Display;
import android.view.WindowManager;
import com.adobe.air.wand.connection.Connection;
import com.adobe.air.wand.message.MessageManager;
import com.adobe.air.wand.message.json.JSONMessageManager;
import com.adobe.air.wand.motionsensor.Accelerometer;
import com.adobe.air.wand.motionsensor.Gyroscope;
import com.adobe.air.wand.motionsensor.Magnetometer;
import com.adobe.air.wand.view.TouchSensor;
import com.adobe.air.wand.view.WandView;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class WandManager {
    private static final String LOG_TAG = "WandManager";
    private Accelerometer mAccelerometer;
    private Display mDisplay;
    private Gyroscope mGyroscope;
    private Magnetometer mMagnetometer;
    private MessageManager mMessageManager;
    private TaskManager mTaskManager;
    private TouchSensor mTouchSensor;
    private Vibrator mVibrator;
    private Connection mWandConnection;
    private WandView mWandView;
    private String mProtocolVersion = null;
    private boolean mIsDisposed = false;
    private boolean mHasFocus = false;
    private boolean mListenToConfigChange = false;

    private class ConnectionListener implements Connection.Listener {
        private ConnectionListener() {
        }

        @Override // com.adobe.air.wand.connection.Connection.Listener
        public void onConnectionOpen(String protocolVersion) {
            try {
                WandManager.this.mProtocolVersion = protocolVersion;
                WandManager.this.mWandView.setScreenOrientation(WandView.ScreenOrientation.LANDSCAPE);
                WandManager.this.mWandView.loadCompanionView();
            } catch (Throwable th) {
            }
        }

        @Override // com.adobe.air.wand.connection.Connection.Listener
        public void onConnectionClose() {
            try {
                WandManager.this.mProtocolVersion = null;
                WandManager.this.loadDefaultView();
            } catch (Throwable th) {
            }
        }

        @Override // com.adobe.air.wand.connection.Connection.Listener
        public void onConnectSuccess() {
        }

        @Override // com.adobe.air.wand.connection.Connection.Listener
        public void onConnectError() {
        }

        @Override // com.adobe.air.wand.connection.Connection.Listener
        public void onDisconnectSuccess() {
        }

        @Override // com.adobe.air.wand.connection.Connection.Listener
        public void onDisconnectError() {
        }

        @Override // com.adobe.air.wand.connection.Connection.Listener
        public void onReceive(String message) {
            WandManager.this.mTaskManager.handleRemoteMessage(message);
        }

        @Override // com.adobe.air.wand.connection.Connection.Listener
        public void updateConnectionToken(String connectionToken) {
            WandManager.this.mWandView.updateConnectionToken(connectionToken);
        }
    }

    private class ViewListener implements WandView.Listener {
        private ViewListener() {
        }

        @Override // com.adobe.air.wand.view.WandView.Listener
        public String getConnectionToken() {
            try {
                return WandManager.this.mWandConnection.getConnectionToken();
            } catch (Exception e) {
                return "";
            }
        }

        @Override // com.adobe.air.wand.view.WandView.Listener
        public void onLoadCompanion(Configuration currentConfiguration) throws Exception {
            if (currentConfiguration.orientation == 2) {
                WandManager.this.mWandConnection.onReadyForConnection();
            } else {
                WandManager.this.mListenToConfigChange = true;
            }
        }
    }

    private class TaskListener implements TaskManager.Listener {
        private TaskListener() {
        }

        @Override // com.adobe.air.wand.TaskManager.Listener
        public void sendConnectionMessage(String message) throws Exception {
            WandManager.this.mWandConnection.send(message);
        }

        @Override // com.adobe.air.wand.TaskManager.Listener
        public void setScreenOrientation(WandView.ScreenOrientation orientation) throws Exception {
            WandManager.this.mWandView.setScreenOrientation(orientation);
        }

        @Override // com.adobe.air.wand.TaskManager.Listener
        public void drawImage(Bitmap image) throws Exception {
            WandManager.this.mWandView.drawImage(image);
        }

        @Override // com.adobe.air.wand.TaskManager.Listener
        public String getRequestedProtocolVerison() throws Exception {
            if (WandManager.this.mProtocolVersion == null) {
                throw new Exception("No active connection.");
            }
            return WandManager.this.mProtocolVersion;
        }
    }

    public WandManager(Activity activity, WandView wandView, Connection wandConnection) throws Exception {
        this.mWandConnection = null;
        this.mWandView = null;
        this.mTaskManager = null;
        this.mMessageManager = null;
        this.mAccelerometer = null;
        this.mMagnetometer = null;
        this.mGyroscope = null;
        this.mVibrator = null;
        this.mDisplay = null;
        this.mTouchSensor = null;
        ConnectionChangeReceiver.resisterWandConnection(wandConnection);
        this.mWandConnection = wandConnection;
        this.mWandConnection.registerListener(new ConnectionListener());
        this.mWandView = wandView;
        this.mWandView.registerListener(new ViewListener());
        this.mMessageManager = new JSONMessageManager();
        this.mTouchSensor = wandView.getTouchSensor();
        this.mAccelerometer = new Accelerometer(activity);
        this.mMagnetometer = new Magnetometer(activity);
        this.mGyroscope = new Gyroscope(activity);
        if (activity != null) {
            this.mVibrator = (Vibrator) activity.getSystemService("vibrator");
            WindowManager wm = (WindowManager) activity.getSystemService("window");
            this.mDisplay = wm.getDefaultDisplay();
            this.mTaskManager = new TaskManager(this.mMessageManager, this.mDisplay, this.mTouchSensor, this.mAccelerometer, this.mMagnetometer, this.mGyroscope, this.mVibrator);
            this.mTaskManager.registerListener(new TaskListener());
            return;
        }
        throw new Exception("Cannot find application context while initializing.");
    }

    public void focus(boolean hasFocus) throws Exception {
        if (this.mIsDisposed) {
            throw new Exception("WandManager has been disposed");
        }
        if (hasFocus) {
            setDefaultOrientation();
            this.mWandConnection.connect();
        } else {
            loadDefaultView();
            this.mWandConnection.disconnect();
        }
        this.mHasFocus = hasFocus;
    }

    public boolean hasFocus() {
        return this.mHasFocus;
    }

    public void onConfigurationChanged(Configuration config) throws Exception {
        if (this.mListenToConfigChange && config.orientation == 2) {
            this.mListenToConfigChange = false;
            this.mWandConnection.onReadyForConnection();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void loadDefaultView() throws Exception {
        try {
            this.mAccelerometer.stop();
            this.mTaskManager.terminateRunningTasks();
            setDefaultOrientation();
            this.mWandView.loadDefaultView();
        } catch (Exception e) {
            throw e;
        }
    }

    private void setDefaultOrientation() throws Exception {
        this.mWandView.setScreenOrientation(WandView.ScreenOrientation.INHERIT);
    }

    public void dispose() {
        this.mIsDisposed = true;
        this.mTaskManager.terminateRunningTasks();
        this.mTaskManager.unregisterListener();
        this.mTaskManager = null;
        this.mWandView.unregisterListener();
        this.mWandView = null;
        this.mAccelerometer.dispose();
        this.mAccelerometer = null;
        this.mDisplay = null;
        this.mMessageManager = null;
        this.mTouchSensor = null;
        this.mVibrator = null;
        this.mWandConnection.unregisterListener();
        this.mWandConnection = null;
        ConnectionChangeReceiver.unresisterWandConnection();
    }
}
