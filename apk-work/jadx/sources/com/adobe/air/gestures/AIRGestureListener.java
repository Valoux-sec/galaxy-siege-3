package com.adobe.air.gestures;

import android.content.Context;
import android.os.Build;
import android.view.GestureDetector;
import android.view.MotionEvent;
import android.view.ScaleGestureDetector;
import android.view.ViewConfiguration;
import com.adobe.air.AIRWindowSurfaceView;
import com.adobe.air.SystemCapabilities;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AIRGestureListener implements GestureDetector.OnGestureListener, GestureDetector.OnDoubleTapListener, ScaleGestureDetector.OnScaleGestureListener {
    private static final String LOG_TAG = "AIRGestureListener";
    private static final int MAX_TOUCH_POINTS = 2;
    private static final float MM_PER_INCH = 25.4f;
    private static final float _FP_GESTURE_PAN_THRESHOLD_MM = 3.0f;
    private static final float _FP_GESTURE_ROTATION_THRESHOLD_DEGREES = 15.0f;
    private static final float _FP_GESTURE_SWIPE_PRIMARY_AXIS_MIN_MM = 10.0f;
    private static final float _FP_GESTURE_SWIPE_SECONDARY_AXIS_MAX_MM = 5.0f;
    private static final float _FP_GESTURE_ZOOM_PER_AXIS_THRESHOLD_MM = 3.0f;
    private static final float _FP_GESTURE_ZOOM_THRESHOLD_MM = 8.0f;
    private static final int kGestureAll = 8;
    private static final int kGestureBegin = 2;
    private static final int kGestureEnd = 4;
    private static final int kGesturePan = 1;
    private static final int kGestureRotate = 2;
    private static final int kGestureSwipe = 5;
    private static final int kGestureTwoFingerTap = 3;
    private static final int kGestureUpdate = 1;
    private static final int kGestureZoom = 0;
    private static int screenPPI = 0;
    private TouchPoint mSecondaryPointOfTwoFingerTap;
    private AIRWindowSurfaceView mSurfaceView;
    private float mPreviousAbsoluteRotation = 0.0f;
    private boolean mInRotateTransformGesture = false;
    private boolean mInZoomTransformGesture = false;
    private boolean mInZoomTransformGestureX = false;
    private boolean mInZoomTransformGestureY = false;
    private boolean mInPanTransformGesture = false;
    private float mPreviousRotateLocX = 0.0f;
    private float mPreviousRotateLocY = 0.0f;
    private float mPreviousZoomLocX = 0.0f;
    private float mPreviousZoomLocY = 0.0f;
    private float mPreviousPanLocX = 0.0f;
    private float mPreviousPanLocY = 0.0f;
    private long mTwoFingerTapStartTime = 0;
    private boolean mDidOccurTwoFingerGesture = false;
    private int mCouldBeTwoFingerTap = 0;
    private TouchPoint mPrimaryPointOfTwoFingerTap = null;
    private boolean mCheckForSwipe = true;
    private TouchPoint[] mDownTouchPoints = new TouchPoint[2];

    private native boolean nativeOnGestureListener(int i, int i2, boolean z, float f, float f2, float f3, float f4, float f5, float f6, float f7, float f8);

    private class TouchPoint {
        private int pid;
        private float x;
        private float y;

        TouchPoint() {
            this.x = 0.0f;
            this.y = 0.0f;
            this.pid = 0;
        }

        TouchPoint(float xVal, float yVal, int pointerID) {
            this.x = xVal;
            this.y = yVal;
            this.pid = pointerID;
        }

        /* JADX INFO: Access modifiers changed from: private */
        public void assign(float xVal, float yVal, int pointerID) {
            this.x = xVal;
            this.y = yVal;
            this.pid = pointerID;
        }
    }

    public AIRGestureListener(Context context, AIRWindowSurfaceView aSurfaceView) {
        this.mSecondaryPointOfTwoFingerTap = null;
        this.mSurfaceView = aSurfaceView;
        for (int i = 0; i < 2; i++) {
            this.mDownTouchPoints[i] = new TouchPoint();
        }
        this.mSecondaryPointOfTwoFingerTap = new TouchPoint();
        screenPPI = SystemCapabilities.GetScreenDPI(context);
    }

    public TouchPoint getDownTouchPoint(int pid) {
        if (pid < 0 || pid >= 2) {
            return null;
        }
        return this.mDownTouchPoints[pid];
    }

    public void setDownTouchPoint(float x, float y, int pid) {
        if (pid >= 0 && pid < 2) {
            this.mDownTouchPoints[pid].assign(x, y, pid);
        }
    }

    public void setCouldBeTwoFingerTap(int iVal) {
        this.mCouldBeTwoFingerTap = iVal;
        if (iVal == 0) {
            this.mTwoFingerTapStartTime = System.currentTimeMillis();
            this.mDidOccurTwoFingerGesture = false;
        }
    }

    public int getCouldBeTwoFingerTap() {
        return this.mCouldBeTwoFingerTap;
    }

    public void setSecondaryPointOfTwoFingerTap(float x, float y, int pid) {
        this.mSecondaryPointOfTwoFingerTap = new TouchPoint(x, y, pid);
    }

    public void setPrimaryPointOfTwoFingerTap(float x, float y, int pid) {
        this.mPrimaryPointOfTwoFingerTap = new TouchPoint(x, y, pid);
    }

    public void mayStartNewTransformGesture() {
        this.mInRotateTransformGesture = false;
        this.mInZoomTransformGesture = false;
        this.mInZoomTransformGestureX = false;
        this.mInZoomTransformGestureY = false;
        this.mInPanTransformGesture = false;
    }

    public boolean getCheckForSwipe() {
        return this.mCheckForSwipe;
    }

    public void setCheckForSwipe(boolean aVal) {
        this.mCheckForSwipe = aVal;
    }

    public boolean endTwoFingerGesture() {
        int multitouchMode = this.mSurfaceView.getMultitouchMode();
        this.mSurfaceView.getClass();
        if (multitouchMode == 2) {
            long currentTime = System.currentTimeMillis();
            if (!this.mDidOccurTwoFingerGesture && this.mCouldBeTwoFingerTap == 3 && currentTime - this.mTwoFingerTapStartTime < ViewConfiguration.getTapTimeout()) {
                onTwoFingerTap();
            }
            endRotateGesture();
            endPanGesture();
        }
        return true;
    }

    private void endRotateGesture() {
        int multitouchMode = this.mSurfaceView.getMultitouchMode();
        this.mSurfaceView.getClass();
        if (multitouchMode == 2 && this.mInRotateTransformGesture) {
            float locX = this.mPreviousRotateLocX;
            float locY = this.mPreviousRotateLocY;
            nativeOnGestureListener(4, 2, true, locX, locY, 1.0f, 1.0f, 0.0f, 0.0f, 0.0f, 0.0f);
            this.mInRotateTransformGesture = false;
        }
    }

    private void endZoomGesture() {
        int multitouchMode = this.mSurfaceView.getMultitouchMode();
        this.mSurfaceView.getClass();
        if (multitouchMode == 2 && this.mInZoomTransformGesture) {
            float locX = this.mPreviousZoomLocX;
            float locY = this.mPreviousZoomLocY;
            nativeOnGestureListener(4, 0, true, locX, locY, 1.0f, 1.0f, 0.0f, 0.0f, 0.0f, 0.0f);
            this.mInZoomTransformGesture = false;
            this.mInZoomTransformGestureX = false;
            this.mInZoomTransformGestureY = false;
        }
    }

    private void endPanGesture() {
        int multitouchMode = this.mSurfaceView.getMultitouchMode();
        this.mSurfaceView.getClass();
        if (multitouchMode == 2 && this.mInPanTransformGesture) {
            float locX = this.mPreviousPanLocX;
            float locY = this.mPreviousPanLocY;
            nativeOnGestureListener(4, 1, true, locX, locY, 1.0f, 1.0f, 0.0f, 0.0f, 0.0f, 0.0f);
            this.mInPanTransformGesture = false;
        }
    }

    @Override // android.view.GestureDetector.OnGestureListener
    public boolean onDown(MotionEvent e) {
        return true;
    }

    @Override // android.view.GestureDetector.OnGestureListener
    public boolean onFling(MotionEvent e1, MotionEvent e2, float velocityX, float velocityY) {
        return true;
    }

    @Override // android.view.GestureDetector.OnGestureListener
    public void onLongPress(MotionEvent e) {
    }

    @Override // android.view.GestureDetector.OnGestureListener
    public boolean onScroll(MotionEvent e1, MotionEvent e2, float distanceX, float distanceY) {
        int pid_swipe;
        boolean isSwipe;
        int multitouchMode = this.mSurfaceView.getMultitouchMode();
        this.mSurfaceView.getClass();
        if (multitouchMode != 2) {
            return true;
        }
        float rotation = 0.0f;
        float offsetX = 0.0f;
        float offsetY = 0.0f;
        if (e2.getPointerCount() == 2) {
            int gesturePhase = 1;
            float locX = (e2.getX(0) + e2.getX(1)) / 2.0f;
            float locY = (e2.getY(0) + e2.getY(1)) / 2.0f;
            TouchPoint[] currentTouchPoint = new TouchPoint[2];
            for (int i = 0; i < 2; i++) {
                currentTouchPoint[i] = new TouchPoint(e2.getX(i), e2.getY(i), e2.getPointerId(i));
            }
            int pid1 = currentTouchPoint[0].pid;
            int pid2 = currentTouchPoint[1].pid;
            if (pid1 >= 0 && pid1 < 2 && pid2 >= 0 && pid2 < 2) {
                if (!this.mInPanTransformGesture) {
                    float absoluteRotation = getRotation(this.mDownTouchPoints[pid1], this.mDownTouchPoints[pid2], currentTouchPoint[0], currentTouchPoint[1]);
                    if (Math.abs(absoluteRotation) > 180.0f) {
                        absoluteRotation = absoluteRotation > 0.0f ? (360.0f - absoluteRotation) * (-1.0f) : absoluteRotation + 360.0f;
                    }
                    if (this.mInRotateTransformGesture || Math.abs(absoluteRotation) > _FP_GESTURE_ROTATION_THRESHOLD_DEGREES) {
                        if (!this.mInRotateTransformGesture) {
                            gesturePhase = 2;
                            this.mInRotateTransformGesture = true;
                            this.mPreviousAbsoluteRotation = 0.0f;
                            this.mDidOccurTwoFingerGesture = true;
                        }
                        float rotation2 = absoluteRotation - this.mPreviousAbsoluteRotation;
                        if (Math.abs(rotation2) > 180.0f) {
                            rotation2 = rotation2 > 0.0f ? (360.0f - rotation2) * (-1.0f) : rotation2 + 360.0f;
                        }
                        this.mPreviousAbsoluteRotation = absoluteRotation;
                        this.mPreviousRotateLocX = locX;
                        this.mPreviousRotateLocY = locY;
                        nativeOnGestureListener(gesturePhase, 2, true, locX, locY, 1.0f, 1.0f, rotation2, 0.0f, 0.0f, 0.0f);
                        rotation = 0.0f;
                    }
                }
                if (!this.mInZoomTransformGesture && !this.mInRotateTransformGesture) {
                    if (isPanGesture(this.mDownTouchPoints[pid1], this.mDownTouchPoints[pid2], currentTouchPoint[0], currentTouchPoint[1])) {
                        if (!this.mInPanTransformGesture) {
                            gesturePhase = 2;
                            this.mInPanTransformGesture = true;
                            this.mDidOccurTwoFingerGesture = true;
                        }
                        float offsetX2 = (-1.0f) * distanceX;
                        float offsetY2 = (-1.0f) * distanceY;
                        this.mPreviousPanLocX = locX;
                        this.mPreviousPanLocY = locY;
                        nativeOnGestureListener(gesturePhase, 1, true, locX, locY, 1.0f, 1.0f, rotation, offsetX2, offsetY2, 0.0f);
                    } else if (this.mInPanTransformGesture) {
                        endPanGesture();
                        setDownTouchPoint(currentTouchPoint[0].x, currentTouchPoint[0].y, currentTouchPoint[0].pid);
                        setDownTouchPoint(currentTouchPoint[1].x, currentTouchPoint[1].y, currentTouchPoint[1].pid);
                    }
                }
            }
        } else if (e2.getPointerCount() == 1 && (pid_swipe = e2.getPointerId(0)) >= 0 && pid_swipe < 2 && this.mCheckForSwipe && e1.getPointerCount() == 1) {
            float velocity = 0.0f;
            float delta_x = e2.getX(0) - this.mDownTouchPoints[pid_swipe].x;
            float delta_y = e2.getY(0) - this.mDownTouchPoints[pid_swipe].y;
            if ((Math.abs(delta_x) * MM_PER_INCH) / screenPPI >= _FP_GESTURE_SWIPE_PRIMARY_AXIS_MIN_MM && (Math.abs(delta_y) * MM_PER_INCH) / screenPPI <= _FP_GESTURE_SWIPE_SECONDARY_AXIS_MAX_MM) {
                isSwipe = true;
                offsetX = delta_x > 0.0f ? 1.0f : -1.0f;
                offsetY = 0.0f;
                velocity = ((e2.getX(0) - e1.getX(0)) / (e2.getEventTime() - e1.getEventTime())) * 1000.0f;
            } else if ((Math.abs(delta_y) * MM_PER_INCH) / screenPPI >= _FP_GESTURE_SWIPE_PRIMARY_AXIS_MIN_MM && (Math.abs(delta_x) * MM_PER_INCH) / screenPPI <= _FP_GESTURE_SWIPE_SECONDARY_AXIS_MAX_MM) {
                isSwipe = true;
                offsetX = 0.0f;
                offsetY = delta_y > 0.0f ? 1.0f : -1.0f;
                velocity = ((e2.getY(0) - e1.getY(0)) / (e2.getEventTime() - e1.getEventTime())) * 1000.0f;
            } else {
                isSwipe = false;
            }
            if (isSwipe) {
                float locX2 = e1.getX(0);
                float locY2 = e2.getY(0);
                if (velocity < 0.0f) {
                    velocity *= -1.0f;
                }
                nativeOnGestureListener(8, 5, true, locX2, locY2, 1.0f, 1.0f, 0.0f, offsetX, offsetY, velocity);
                this.mCheckForSwipe = false;
            }
        }
        return true;
    }

    @Override // android.view.GestureDetector.OnGestureListener
    public void onShowPress(MotionEvent e) {
    }

    public boolean onTwoFingerTap() {
        int multitouchMode = this.mSurfaceView.getMultitouchMode();
        this.mSurfaceView.getClass();
        if (multitouchMode == 2) {
            float locX = (this.mSecondaryPointOfTwoFingerTap.x + this.mPrimaryPointOfTwoFingerTap.x) / 2.0f;
            float locY = (this.mSecondaryPointOfTwoFingerTap.y + this.mPrimaryPointOfTwoFingerTap.y) / 2.0f;
            boolean retVal = 1 != 0 && nativeOnGestureListener(8, 3, false, locX, locY, 1.0f, 1.0f, 0.0f, 0.0f, 0.0f, 0.0f);
            this.mCouldBeTwoFingerTap = 0;
            return retVal;
        }
        return true;
    }

    @Override // android.view.GestureDetector.OnDoubleTapListener
    public boolean onSingleTapConfirmed(MotionEvent me) {
        return true;
    }

    @Override // android.view.GestureDetector.OnGestureListener
    public boolean onSingleTapUp(MotionEvent e) {
        return true;
    }

    @Override // android.view.GestureDetector.OnDoubleTapListener
    public boolean onDoubleTap(MotionEvent me) {
        if (me.getPointerCount() == 1) {
            return 1 != 0 && this.mSurfaceView.nativeOnDoubleClickListener(me.getX(0), me.getY(0));
        }
        return true;
    }

    @Override // android.view.GestureDetector.OnDoubleTapListener
    public boolean onDoubleTapEvent(MotionEvent e) {
        return true;
    }

    @Override // android.view.ScaleGestureDetector.OnScaleGestureListener
    public boolean onScaleBegin(ScaleGestureDetector detector) {
        if (this.mInZoomTransformGesture) {
            endZoomGesture();
            return true;
        }
        return true;
    }

    @Override // android.view.ScaleGestureDetector.OnScaleGestureListener
    public boolean onScale(ScaleGestureDetector detector) {
        int multitouchMode = this.mSurfaceView.getMultitouchMode();
        this.mSurfaceView.getClass();
        if (multitouchMode != 2) {
            return true;
        }
        int gesturePhase = 1;
        float locX = detector.getFocusX();
        float locY = detector.getFocusY();
        float scaleX = 1.0f;
        float scaleY = 1.0f;
        double initialDistance = detector.getPreviousSpan();
        double currentDistance = detector.getCurrentSpan();
        double deltaDistance = Math.abs(currentDistance - initialDistance);
        double deltaDistanceX = 0.0d;
        double deltaDistanceY = 0.0d;
        if (Build.VERSION.SDK_INT >= 11) {
            deltaDistanceX = Math.abs(detector.getCurrentSpanX() - detector.getPreviousSpanX());
            deltaDistanceY = Math.abs(detector.getCurrentSpanY() - detector.getPreviousSpanY());
        }
        if (initialDistance != 0.0d) {
            if (this.mInZoomTransformGesture || (25.399999618530273d * deltaDistance) / ((double) screenPPI) > 8.0d) {
                if (!this.mInZoomTransformGesture) {
                    this.mInZoomTransformGesture = true;
                    gesturePhase = 2;
                    this.mDidOccurTwoFingerGesture = true;
                }
                if (Build.VERSION.SDK_INT >= 11) {
                    if (detector.getPreviousSpanX() != 0.0f && detector.getCurrentSpanX() != 0.0f && (this.mInZoomTransformGestureX || (25.399999618530273d * deltaDistanceX) / ((double) screenPPI) > 3.0d)) {
                        scaleX = Math.abs(detector.getCurrentSpanX() / detector.getPreviousSpanX());
                        this.mInZoomTransformGestureX = true;
                    }
                    if (detector.getPreviousSpanY() != 0.0f && detector.getCurrentSpanY() != 0.0f && (this.mInZoomTransformGestureY || (25.399999618530273d * deltaDistanceY) / ((double) screenPPI) > 3.0d)) {
                        scaleY = Math.abs(detector.getCurrentSpanY() / detector.getPreviousSpanY());
                        this.mInZoomTransformGestureY = true;
                    }
                } else {
                    float scaleFactor = detector.getScaleFactor();
                    scaleX = scaleFactor;
                    scaleY = scaleFactor;
                }
                this.mPreviousZoomLocX = locX;
                this.mPreviousZoomLocY = locY;
                nativeOnGestureListener(gesturePhase, 0, true, locX, locY, scaleX, scaleY, 0.0f, 0.0f, 0.0f, 0.0f);
                return true;
            }
            return false;
        }
        return false;
    }

    @Override // android.view.ScaleGestureDetector.OnScaleGestureListener
    public void onScaleEnd(ScaleGestureDetector detector) {
        int multitouchMode = this.mSurfaceView.getMultitouchMode();
        this.mSurfaceView.getClass();
        if (multitouchMode == 2 && this.mInZoomTransformGesture) {
            float scaleFactor = detector.getScaleFactor();
            nativeOnGestureListener(4, 0, true, this.mPreviousZoomLocX, this.mPreviousZoomLocY, scaleFactor, scaleFactor, 0.0f, 0.0f, 0.0f, 0.0f);
        }
    }

    private float getRotation(TouchPoint initial_pt1, TouchPoint initial_pt2, TouchPoint current_pt1, TouchPoint current_pt2) {
        if (initial_pt1.pid == current_pt1.pid && initial_pt2.pid == current_pt2.pid) {
            double theta_initial = (Math.atan2(initial_pt2.y - initial_pt1.y, initial_pt2.x - initial_pt1.x) * 180.0d) / 3.141592653589793d;
            double theta_current = (Math.atan2(current_pt2.y - current_pt1.y, current_pt2.x - current_pt1.x) * 180.0d) / 3.141592653589793d;
            float rotation = (float) (theta_current - theta_initial);
            return rotation;
        }
        return 0.0f;
    }

    private boolean isPanGesture(TouchPoint initial_pt1, TouchPoint initial_pt2, TouchPoint current_pt1, TouchPoint current_pt2) {
        float delta_pt1_x = current_pt1.x - initial_pt1.x;
        float delta_pt1_y = current_pt1.y - initial_pt1.y;
        float delta_pt2_x = current_pt2.x - initial_pt2.x;
        float delta_pt2_y = current_pt2.y - initial_pt2.y;
        float minTranslation_x = Math.min(Math.abs(delta_pt1_x), Math.abs(delta_pt2_x));
        float minTranslation_y = Math.min(Math.abs(delta_pt1_y), Math.abs(delta_pt2_y));
        double absoluteTranslation = Math.sqrt((minTranslation_x * minTranslation_x) + (minTranslation_y * minTranslation_y));
        return ((delta_pt1_x >= 0.0f && delta_pt2_x >= 0.0f) || (delta_pt1_x <= 0.0f && delta_pt2_x <= 0.0f)) && ((delta_pt1_y >= 0.0f && delta_pt2_y >= 0.0f) || (delta_pt1_y <= 0.0f && delta_pt2_y <= 0.0f)) && (this.mInPanTransformGesture || absoluteTranslation > ((double) ((3.0f * ((float) screenPPI)) / MM_PER_INCH)));
    }

    private double distanceBetweenPoints(TouchPoint pt1, TouchPoint pt2) {
        return Math.sqrt(Math.pow(pt2.x - pt1.x, 2.0d) + Math.pow(pt2.y - pt1.y, 2.0d));
    }
}
