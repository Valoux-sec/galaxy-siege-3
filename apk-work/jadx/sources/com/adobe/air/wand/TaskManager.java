package com.adobe.air.wand;

import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.os.Build;
import android.os.SystemClock;
import android.os.Vibrator;
import android.util.Base64;
import android.view.Display;
import com.adobe.air.TouchEventData;
import com.adobe.air.wand.message.Message;
import com.adobe.air.wand.message.MessageDataArray;
import com.adobe.air.wand.message.MessageDataObject;
import com.adobe.air.wand.message.MessageManager;
import com.adobe.air.wand.message.Notification;
import com.adobe.air.wand.message.Request;
import com.adobe.air.wand.message.Response;
import com.adobe.air.wand.motionsensor.Accelerometer;
import com.adobe.air.wand.motionsensor.Gyroscope;
import com.adobe.air.wand.motionsensor.Magnetometer;
import com.adobe.air.wand.motionsensor.MotionSensor;
import com.adobe.air.wand.view.GestureEventData;
import com.adobe.air.wand.view.TouchSensor;
import com.adobe.air.wand.view.WandView;
import java.util.ArrayList;
import java.util.Date;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class TaskManager {
    protected static final String GESTURE_PHASE_ALL = "ALL";
    protected static final String GESTURE_PHASE_BEGIN = "BEGIN";
    protected static final String GESTURE_PHASE_END = "END";
    protected static final String GESTURE_PHASE_UPDATE = "UPDATE";
    protected static final String GESTURE_TYPE_PAN = "GESTURE_PAN";
    protected static final String GESTURE_TYPE_ROTATE = "GESTURE_ROTATE";
    protected static final String GESTURE_TYPE_SWIPE = "GESTURE_SWIPE";
    protected static final String GESTURE_TYPE_TWO_FINGER_TAP = "GESTURE_TWO_FINGER_TAP";
    protected static final String GESTURE_TYPE_ZOOM = "GESTURE_ZOOM";
    private static final String LOG_TAG = "TaskManager";
    protected static final int MOTION_SENSOR_MINIMUM_INTERVAL = 16;
    protected static final String NAME_NOTIFICATION_ACCELEROMETER = "accelerometer";
    protected static final String NAME_NOTIFICATION_ACCELEROMETER_DATA = "acc";
    protected static final String NAME_NOTIFICATION_DURATION = "duration";
    protected static final String NAME_NOTIFICATION_GYROSCOPE = "gyroscope";
    protected static final String NAME_NOTIFICATION_GYROSCOPE_DATA = "gyro";
    protected static final String NAME_NOTIFICATION_INTERVAL = "interval";
    protected static final String NAME_NOTIFICATION_IS_PRIMARY_TOUCH_POINT = "isPrimaryTouchPoint";
    protected static final String NAME_NOTIFICATION_IS_TRANSFORM = "isTransform";
    protected static final String NAME_NOTIFICATION_LOCAL_X = "localX";
    protected static final String NAME_NOTIFICATION_LOCAL_Y = "localY";
    protected static final String NAME_NOTIFICATION_MAGNETOMETER = "magnetometer";
    protected static final String NAME_NOTIFICATION_MAGNETOMETER_DATA = "mag";
    protected static final String NAME_NOTIFICATION_MESSAGE = "message";
    protected static final String NAME_NOTIFICATION_OFFSET_X = "offsetX";
    protected static final String NAME_NOTIFICATION_OFFSET_Y = "offsetY";
    protected static final String NAME_NOTIFICATION_PHASE = "phase";
    protected static final String NAME_NOTIFICATION_PRESSURE = "pressure";
    protected static final String NAME_NOTIFICATION_ROTATION = "rotation";
    protected static final String NAME_NOTIFICATION_SCALE_X = "scaleX";
    protected static final String NAME_NOTIFICATION_SCALE_Y = "scaleY";
    protected static final String NAME_NOTIFICATION_SCREEN_DIMENSIONS = "screenDimensions";
    protected static final String NAME_NOTIFICATION_SIZE_X = "sizeX";
    protected static final String NAME_NOTIFICATION_SIZE_Y = "sizeY";
    protected static final String NAME_NOTIFICATION_START = "start";
    protected static final String NAME_NOTIFICATION_TIMESTAMP = "timestamp";
    protected static final String NAME_NOTIFICATION_TOUCH_POINT_ID = "touchPointID";
    protected static final String NAME_NOTIFICATION_TYPE = "type";
    protected static final String NAME_NOTIFICATION_VIBRATOR = "vibrator";
    protected static final String SCREEN_DIMENSIONS_HEIGHT = "height";
    protected static final String SCREEN_DIMENSIONS_WIDTH = "width";
    protected static final String TOUCH_TYPE_BEGIN = "TOUCH_BEGIN";
    protected static final String TOUCH_TYPE_END = "TOUCH_END";
    protected static final String TOUCH_TYPE_MOVE = "TOUCH_MOVE";
    private final Accelerometer mAccelerometer;
    private final Display mDisplay;
    private final Gyroscope mGyroscope;
    private Listener mListener = null;
    private final Magnetometer mMagnetometer;
    private final MessageManager mMessageManager;
    private final TouchSensor mTouchSensor;
    private final Vibrator mVibrator;

    public interface Listener {
        void drawImage(Bitmap bitmap) throws Exception;

        String getRequestedProtocolVerison() throws Exception;

        void sendConnectionMessage(String str) throws Exception;

        void setScreenOrientation(WandView.ScreenOrientation screenOrientation) throws Exception;
    }

    public enum MessageTitle {
        ACCELEROMETER_EVENT("ACCELEROMETER_EVENT"),
        MAGNETOMETER_EVENT("MAGNETOMETER_EVENT"),
        GYROSCOPE_EVENT("GYROSCOPE_EVENT"),
        TOUCH_EVENT("TOUCH_EVENT"),
        GESTURE_EVENT("GESTURE_EVENT"),
        VIBRATE("VIBRATE"),
        DRAW_IMAGE("DRAW_IMAGE"),
        HARDWARE_SPECIFICATIONS("HARDWARE_SPECIFICATIONS"),
        ERROR_LOG("ERROR_LOG");

        private final String mTitle;

        MessageTitle(String title) {
            this.mTitle = title;
        }

        @Override // java.lang.Enum
        public String toString() {
            return this.mTitle;
        }
    }

    public TaskManager(MessageManager messageManager, Display display, TouchSensor touchSensor, Accelerometer accelerometer, Magnetometer magnetometer, Gyroscope gyroscope, Vibrator vibrator) throws Exception {
        if (messageManager == null) {
            throw new Exception("Invalid MessageManager");
        }
        this.mMessageManager = messageManager;
        if (accelerometer == null) {
            throw new Exception("Invalid Accelerometer");
        }
        this.mAccelerometer = accelerometer;
        if (magnetometer == null) {
            throw new Exception("Invalid Magnetometer");
        }
        this.mMagnetometer = magnetometer;
        if (gyroscope == null) {
            throw new Exception("Invalid Gyroscope");
        }
        this.mGyroscope = gyroscope;
        this.mVibrator = vibrator;
        if (display == null) {
            throw new Exception("Invalid Display");
        }
        this.mDisplay = display;
        if (touchSensor == null) {
            throw new Exception("Invalid TouchSensor");
        }
        this.mTouchSensor = touchSensor;
        this.mTouchSensor.setListener(new TouchSensor.Listener() { // from class: com.adobe.air.wand.TaskManager.1
            @Override // com.adobe.air.wand.view.TouchSensor.Listener
            public void onTouchEvent(TouchEventData touchEvent) {
                TaskManager.this.sendTouchEventData(touchEvent);
            }

            @Override // com.adobe.air.wand.view.TouchSensor.Listener
            public void onGestureEvent(GestureEventData gestureEvent) {
                TaskManager.this.sendGestureEventData(gestureEvent);
            }
        });
        this.mAccelerometer.setListener(new MotionSensor.Listener() { // from class: com.adobe.air.wand.TaskManager.2
            @Override // com.adobe.air.wand.motionsensor.MotionSensor.Listener
            public void onSensorChanged(float[] values, long timestamp) {
                TaskManager.this.sendMotionSensorData(values, timestamp, TaskManager.NAME_NOTIFICATION_ACCELEROMETER_DATA, MessageTitle.ACCELEROMETER_EVENT);
            }
        });
        this.mMagnetometer.setListener(new MotionSensor.Listener() { // from class: com.adobe.air.wand.TaskManager.3
            @Override // com.adobe.air.wand.motionsensor.MotionSensor.Listener
            public void onSensorChanged(float[] values, long timestamp) {
                TaskManager.this.sendMotionSensorData(values, timestamp, TaskManager.NAME_NOTIFICATION_MAGNETOMETER_DATA, MessageTitle.MAGNETOMETER_EVENT);
            }
        });
        this.mGyroscope.setListener(new MotionSensor.Listener() { // from class: com.adobe.air.wand.TaskManager.4
            @Override // com.adobe.air.wand.motionsensor.MotionSensor.Listener
            public void onSensorChanged(float[] values, long timestamp) {
                TaskManager.this.sendMotionSensorData(values, timestamp, TaskManager.NAME_NOTIFICATION_GYROSCOPE_DATA, MessageTitle.GYROSCOPE_EVENT);
            }
        });
    }

    private String[] getGesturePhases(int gesturePhase) {
        ArrayList<String> types = new ArrayList<>();
        if ((gesturePhase & 2) != 0) {
            types.add(GESTURE_PHASE_BEGIN);
        }
        if ((gesturePhase & 1) != 0) {
            types.add(GESTURE_PHASE_UPDATE);
        }
        if ((gesturePhase & 4) != 0) {
            types.add(GESTURE_PHASE_END);
        }
        if ((gesturePhase & 8) != 0) {
            types.add(GESTURE_PHASE_ALL);
        }
        return (String[]) types.toArray(new String[0]);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void sendGestureEventData(GestureEventData gestureEvent) {
        String[] gesturePhases = getGesturePhases(gestureEvent.mPhase);
        for (String str : gesturePhases) {
            try {
                MessageDataObject gesture = this.mMessageManager.createDataObject();
                gesture.put(NAME_NOTIFICATION_PHASE, str);
                switch (gestureEvent.mType) {
                    case 0:
                        gesture.put(NAME_NOTIFICATION_TYPE, GESTURE_TYPE_ZOOM);
                        break;
                    case 1:
                        gesture.put(NAME_NOTIFICATION_TYPE, GESTURE_TYPE_PAN);
                        break;
                    case 2:
                        gesture.put(NAME_NOTIFICATION_TYPE, GESTURE_TYPE_ROTATE);
                        break;
                    case 3:
                        gesture.put(NAME_NOTIFICATION_TYPE, GESTURE_TYPE_TWO_FINGER_TAP);
                        break;
                    case 4:
                        gesture.put(NAME_NOTIFICATION_TYPE, GESTURE_TYPE_SWIPE);
                        break;
                }
                gesture.put(NAME_NOTIFICATION_IS_TRANSFORM, gestureEvent.mIsTransform);
                gesture.put(NAME_NOTIFICATION_LOCAL_X, gestureEvent.mXCoord);
                gesture.put(NAME_NOTIFICATION_LOCAL_Y, gestureEvent.mYCoord);
                gesture.put(NAME_NOTIFICATION_SCALE_X, gestureEvent.mScaleX);
                gesture.put(NAME_NOTIFICATION_SCALE_Y, gestureEvent.mScaleY);
                gesture.put(NAME_NOTIFICATION_ROTATION, gestureEvent.mRotation);
                gesture.put(NAME_NOTIFICATION_OFFSET_X, gestureEvent.mOffsetX);
                gesture.put(NAME_NOTIFICATION_OFFSET_Y, gestureEvent.mOffsetY);
                gesture.put(NAME_NOTIFICATION_TIMESTAMP, new Date().getTime());
                String serializedNotification = this.mMessageManager.createSerializedNotification(MessageTitle.GESTURE_EVENT.toString(), gesture);
                if (this.mListener != null) {
                    this.mListener.sendConnectionMessage(serializedNotification);
                }
            } catch (Exception e) {
            }
        }
    }

    private String[] getTouchTypes(int touchType) {
        ArrayList<String> types = new ArrayList<>();
        if ((touchType & 2) != 0) {
            types.add(TOUCH_TYPE_BEGIN);
        }
        if ((touchType & 1) != 0) {
            types.add(TOUCH_TYPE_MOVE);
        }
        if ((touchType & 4) != 0) {
            types.add(TOUCH_TYPE_END);
        }
        return (String[]) types.toArray(new String[0]);
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void sendTouchEventData(TouchEventData touchEvent) {
        String[] touchTypes = getTouchTypes(touchEvent.mTouchEventType);
        for (String str : touchTypes) {
            try {
                MessageDataObject touch = this.mMessageManager.createDataObject();
                touch.put(NAME_NOTIFICATION_TYPE, str);
                touch.put(NAME_NOTIFICATION_IS_PRIMARY_TOUCH_POINT, touchEvent.mIsPrimaryPoint);
                touch.put(NAME_NOTIFICATION_LOCAL_X, touchEvent.mXCoord);
                touch.put(NAME_NOTIFICATION_LOCAL_Y, touchEvent.mYCoord);
                touch.put(NAME_NOTIFICATION_PRESSURE, touchEvent.mPressure);
                touch.put(NAME_NOTIFICATION_SIZE_X, touchEvent.mContactX);
                touch.put(NAME_NOTIFICATION_SIZE_Y, touchEvent.mContactY);
                touch.put(NAME_NOTIFICATION_TOUCH_POINT_ID, touchEvent.mPointerID);
                touch.put(NAME_NOTIFICATION_TIMESTAMP, new Date().getTime());
                String serializedNotification = this.mMessageManager.createSerializedNotification(MessageTitle.TOUCH_EVENT.toString(), touch);
                if (this.mListener != null) {
                    this.mListener.sendConnectionMessage(serializedNotification);
                }
            } catch (Exception e) {
            }
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void sendMotionSensorData(float[] values, long timestamp, String sensorDataFieldName, MessageTitle sensorTitle) {
        try {
            MessageDataObject notificationData = this.mMessageManager.createDataObject();
            long timeDiff = System.currentTimeMillis() - SystemClock.uptimeMillis();
            MessageDataArray sensorValues = this.mMessageManager.createDataArray();
            int valueItr = 0;
            while (valueItr < values.length) {
                sensorValues.put(valueItr, values[valueItr]);
                valueItr++;
            }
            sensorValues.put(valueItr, (timestamp / 1000000) + timeDiff);
            notificationData.put(sensorDataFieldName, sensorValues);
            String serializedNotification = this.mMessageManager.createSerializedNotification(sensorTitle.toString(), notificationData);
            if (this.mListener != null) {
                this.mListener.sendConnectionMessage(serializedNotification);
            }
        } catch (Exception e) {
        }
    }

    public void registerListener(Listener listener) throws Exception {
        if (listener == null) {
            throw new Exception("Invalid listener");
        }
        if (this.mListener != null) {
            throw new Exception("A listener is already registered");
        }
        this.mListener = listener;
    }

    public void unregisterListener() {
        this.mListener = null;
    }

    private void sendLogNotification(String logMessage) {
        if (logMessage != null && !logMessage.equals("")) {
            MessageDataObject logMessageObject = this.mMessageManager.createDataObject();
            try {
                logMessageObject.put("message", logMessage);
                String serializedResponse = this.mMessageManager.createSerializedNotification(MessageTitle.ERROR_LOG.toString(), logMessageObject);
                if (this.mListener != null) {
                    this.mListener.sendConnectionMessage(serializedResponse);
                }
            } catch (Exception e) {
            }
        }
    }

    public void handleRemoteMessage(String message) {
        try {
            Message wwMsg = this.mMessageManager.deserializeWandMessage(message);
            switch (wwMsg.getHeader().getType()) {
                case REQUEST:
                    handleRemoteRequest((Request) wwMsg);
                    break;
                case RESPONSE:
                    handleRemoteResponse((Response) wwMsg);
                    break;
                case NOTIFICATION:
                    handleRemoteNotification((Notification) wwMsg);
                    break;
            }
        } catch (Exception e) {
            String m = message == null ? "null" : message;
            sendLogNotification("Invalid message : \"" + m + "\"");
        }
    }

    private void handleRemoteRequest(Request request) {
        String title = request.getHeader().getTitle();
        if (title.equals(MessageTitle.DRAW_IMAGE.toString())) {
            handleDrawImageRequest(request);
        } else if (title.equals(MessageTitle.HARDWARE_SPECIFICATIONS.toString())) {
            handleHardwareSpecsRequest(request);
        } else {
            sendLogNotification("Unsupported REQUEST title : " + title);
        }
    }

    private void handleRemoteResponse(Response response) {
        String title = response.getHeader().getTitle();
        sendLogNotification("Unsupported RESPONSE title : " + title);
    }

    private boolean isOrAboveV1_1_0() throws Exception {
        return this.mListener != null && Version.isGreaterThanEqualTo(this.mListener.getRequestedProtocolVerison(), "1.1.0");
    }

    private void handleRemoteNotification(Notification notification) throws Exception {
        String title = notification.getHeader().getTitle();
        if (title.equals(MessageTitle.VIBRATE.toString())) {
            handleRemoteVibrateNotification(notification);
            return;
        }
        if (title.equals(MessageTitle.ACCELEROMETER_EVENT.toString())) {
            handleRemoteAccelerometerEventNotification(notification);
            return;
        }
        if (isOrAboveV1_1_0() && title.equals(MessageTitle.MAGNETOMETER_EVENT.toString())) {
            handleRemoteMagnetometerEventNotification(notification);
            return;
        }
        if (isOrAboveV1_1_0() && title.equals(MessageTitle.GYROSCOPE_EVENT.toString())) {
            handleRemoteGyroscopeEventNotification(notification);
            return;
        }
        if (title.equals(MessageTitle.TOUCH_EVENT.toString())) {
            handleRemoteTouchNotification(notification);
        } else if (title.equals(MessageTitle.GESTURE_EVENT.toString())) {
            handleRemoteGestureNotification(notification);
        } else {
            sendLogNotification("Unsupported NOTIFICATION title : " + title);
        }
    }

    void terminateRunningTasks() {
        if (this.mAccelerometer.active()) {
            this.mAccelerometer.stop();
        }
        if (this.mMagnetometer.active()) {
            this.mMagnetometer.stop();
        }
        if (this.mGyroscope.active()) {
            this.mGyroscope.stop();
        }
        if (this.mTouchSensor.activeTouchListening()) {
            this.mTouchSensor.stopTouchEventListening();
        }
        if (this.mTouchSensor.activeGestureListening()) {
            this.mTouchSensor.stopGestureEventListening();
        }
        if (this.mVibrator != null) {
            this.mVibrator.cancel();
        }
    }

    private void handleRemoteAccelerometerEventNotification(Notification notification) {
        try {
            if (!this.mAccelerometer.available()) {
                sendLogNotification("The device does not have an accelerometer");
            } else {
                MessageDataObject notificationData = (MessageDataObject) notification.getData().getNotification();
                if (notificationData.getBoolean(NAME_NOTIFICATION_START)) {
                    if (!this.mAccelerometer.active()) {
                        int interval = notificationData.getInt(NAME_NOTIFICATION_INTERVAL);
                        if (interval < 16) {
                            interval = 16;
                        }
                        this.mAccelerometer.start(interval);
                    } else {
                        sendLogNotification("Already started accelerometer event updates");
                    }
                } else if (this.mAccelerometer.active()) {
                    this.mAccelerometer.stop();
                } else {
                    sendLogNotification("Already stopped accelerometer event updates");
                }
            }
        } catch (Exception e) {
            sendLogNotification("Invalid ACCELEROMETER_EVENT notification");
        }
    }

    private void handleRemoteMagnetometerEventNotification(Notification notification) {
        try {
            if (!this.mMagnetometer.available()) {
                sendLogNotification("The device does not have an magnetometer");
            } else {
                MessageDataObject notificationData = (MessageDataObject) notification.getData().getNotification();
                if (notificationData.getBoolean(NAME_NOTIFICATION_START)) {
                    if (!this.mMagnetometer.active()) {
                        int interval = notificationData.getInt(NAME_NOTIFICATION_INTERVAL);
                        if (interval < 16) {
                            interval = 16;
                        }
                        this.mMagnetometer.start(interval);
                    } else {
                        sendLogNotification("Already started magnetometer event updates");
                    }
                } else if (this.mMagnetometer.active()) {
                    this.mMagnetometer.stop();
                } else {
                    sendLogNotification("Already stopped magnetometer event updates");
                }
            }
        } catch (Exception e) {
            sendLogNotification("Invalid MAGNETOMETER_EVENT notification");
        }
    }

    private void handleRemoteGyroscopeEventNotification(Notification notification) {
        try {
            if (!this.mGyroscope.available()) {
                sendLogNotification("The device does not have a gyroscope");
            } else {
                MessageDataObject notificationData = (MessageDataObject) notification.getData().getNotification();
                if (notificationData.getBoolean(NAME_NOTIFICATION_START)) {
                    if (!this.mGyroscope.active()) {
                        int interval = notificationData.getInt(NAME_NOTIFICATION_INTERVAL);
                        if (interval < 16) {
                            interval = 16;
                        }
                        this.mGyroscope.start(interval);
                    } else {
                        sendLogNotification("Already started gyroscope event updates");
                    }
                } else if (this.mGyroscope.active()) {
                    this.mGyroscope.stop();
                } else {
                    sendLogNotification("Already stopped gyroscope event updates");
                }
            }
        } catch (Exception e) {
            sendLogNotification("Invalid GYROSCOPE_EVENT notification");
        }
    }

    private void handleRemoteTouchNotification(Notification notification) {
        try {
            MessageDataObject notificationData = (MessageDataObject) notification.getData().getNotification();
            if (notificationData.getBoolean(NAME_NOTIFICATION_START)) {
                if (!this.mTouchSensor.activeTouchListening()) {
                    this.mTouchSensor.startTouchEventListening();
                } else {
                    sendLogNotification("Already started touch event updates");
                }
            } else if (this.mTouchSensor.activeTouchListening()) {
                this.mTouchSensor.stopTouchEventListening();
            } else {
                sendLogNotification("Already stopped touch event updates");
            }
        } catch (Exception e) {
            sendLogNotification("Invalid TOUCH_EVENT notification");
        }
    }

    private void handleRemoteGestureNotification(Notification notification) {
        try {
            MessageDataObject notificationData = (MessageDataObject) notification.getData().getNotification();
            if (notificationData.getBoolean(NAME_NOTIFICATION_START)) {
                if (!this.mTouchSensor.activeGestureListening()) {
                    this.mTouchSensor.startGestureEventListening();
                } else {
                    sendLogNotification("Already started gesture event updates");
                }
            } else if (this.mTouchSensor.activeGestureListening()) {
                this.mTouchSensor.stopGestureEventListening();
            } else {
                sendLogNotification("Already stopped gesture event updates");
            }
        } catch (Exception e) {
            sendLogNotification("Invalid GESTURE_EVENT notification");
        }
    }

    private boolean hasVibrator() {
        if (this.mVibrator == null || Build.VERSION.SDK_INT < 14) {
            return this.mVibrator != null;
        }
        return this.mVibrator.hasVibrator();
    }

    private void handleHardwareSpecsRequest(Request request) {
        try {
            MessageDataObject hardwareSpecsData = this.mMessageManager.createDataObject();
            boolean hasAccelerometer = this.mAccelerometer.available();
            boolean hasMagnetometer = this.mMagnetometer.available();
            boolean hasGyroscope = this.mGyroscope.available();
            Display display = this.mDisplay;
            MessageDataObject dataObj = this.mMessageManager.createDataObject();
            int width = display.getWidth();
            int height = display.getHeight();
            dataObj.put(SCREEN_DIMENSIONS_WIDTH, width);
            dataObj.put(SCREEN_DIMENSIONS_HEIGHT, height);
            hardwareSpecsData.put(NAME_NOTIFICATION_SCREEN_DIMENSIONS, dataObj);
            hardwareSpecsData.put(NAME_NOTIFICATION_ACCELEROMETER, hasAccelerometer);
            hardwareSpecsData.put(NAME_NOTIFICATION_VIBRATOR, hasVibrator());
            if (isOrAboveV1_1_0()) {
                hardwareSpecsData.put(NAME_NOTIFICATION_MAGNETOMETER, hasMagnetometer);
                hardwareSpecsData.put(NAME_NOTIFICATION_GYROSCOPE, hasGyroscope);
            }
            String serializedResponse = this.mMessageManager.createSerializedResponse(request, Response.Status.SUCCESS, hardwareSpecsData);
            if (this.mListener != null) {
                this.mListener.sendConnectionMessage(serializedResponse);
            }
        } catch (Exception e) {
            try {
                String serializedResponse2 = this.mMessageManager.createSerializedErrorResponse(request, e.getMessage());
                if (this.mListener != null) {
                    this.mListener.sendConnectionMessage(serializedResponse2);
                }
            } catch (Exception e2) {
                sendLogNotification("Invalid HARDWARE_SPECIFICATIONS request");
            }
        }
    }

    private void handleRemoteVibrateNotification(Notification notification) {
        try {
            MessageDataObject notificationData = (MessageDataObject) notification.getData().getNotification();
            long vibrateDuration = notificationData.getLong(NAME_NOTIFICATION_DURATION);
            if (vibrateDuration <= 0) {
                sendLogNotification("Invalid vibrate duration.");
            } else if (hasVibrator()) {
                this.mVibrator.vibrate(vibrateDuration);
            } else {
                sendLogNotification("Device does not support vibration");
            }
        } catch (Exception e) {
            sendLogNotification("Invalid VIBRATE notification");
        }
    }

    private void handleDrawImageRequest(Request request) {
        try {
            MessageDataArray args = request.getData().getArguments();
            String base64Image = args.getString(0);
            byte[] imageData = Base64.decode(base64Image, 0);
            if (imageData.length < 4 || imageData[0] != -1 || imageData[1] != -40 || imageData[2] != -1) {
                throw new Exception("Unsupported image format");
            }
            Bitmap image = BitmapFactory.decodeByteArray(imageData, 0, imageData.length);
            if (image == null) {
                throw new Exception("Unable to decode the image");
            }
            if (this.mListener != null) {
                this.mListener.drawImage(image);
            }
            String serializedResponse = this.mMessageManager.createSerializedSuccessResponse(request);
            if (this.mListener != null) {
                this.mListener.sendConnectionMessage(serializedResponse);
            }
        } catch (Exception e) {
            try {
                String serializedResponse2 = this.mMessageManager.createSerializedErrorResponse(request, e.getMessage());
                if (this.mListener != null) {
                    this.mListener.sendConnectionMessage(serializedResponse2);
                }
            } catch (Exception e2) {
                sendLogNotification("Invalid DRAW_IMAGE request");
            }
        }
    }
}
