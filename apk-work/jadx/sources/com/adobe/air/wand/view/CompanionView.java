package com.adobe.air.wand.view;

import android.content.Context;
import android.graphics.Rect;
import android.os.Build;
import android.util.AttributeSet;
import android.view.GestureDetector;
import android.view.KeyEvent;
import android.view.MotionEvent;
import android.view.ScaleGestureDetector;
import android.view.View;
import com.adobe.air.TouchEventData;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class CompanionView extends View {
    private static final String LOG_TAG = "CompanionView";
    static final int POST_TOUCH_MESSAGE_AFTER_DELAY = 0;
    public static final int kTouchActionBegin = 2;
    public static final int kTouchActionEnd = 4;
    public static final int kTouchActionMove = 1;
    public static final int kTouchMetaStateIsEraser = 67108864;
    public static final int kTouchMetaStateIsPen = 33554432;
    public static final int kTouchMetaStateMask = 234881024;
    public static final int kTouchMetaStateSideButton1 = 134217728;
    public final int kMultitouchGesture;
    public final int kMultitouchNone;
    public final int kMultitouchRaw;
    private int mBoundHeight;
    private int mBoundWidth;
    private int mCurrentOrientation;
    private GestureDetector mGestureDetector;
    private GestureListener mGestureListener;
    private boolean mIsFullScreen;
    private int mMultitouchMode;
    private ScaleGestureDetector mScaleGestureDetector;
    private int mSkipHeightFromTop;
    private TouchSensor mTouchSensor;
    private int mVisibleBoundHeight;
    private int mVisibleBoundWidth;

    public CompanionView(Context context) {
        super(context);
        this.kMultitouchNone = 0;
        this.kMultitouchRaw = 1;
        this.kMultitouchGesture = 2;
        this.mSkipHeightFromTop = 0;
        this.mBoundHeight = 0;
        this.mBoundWidth = 0;
        this.mVisibleBoundWidth = 0;
        this.mVisibleBoundHeight = 0;
        this.mMultitouchMode = 2;
        this.mCurrentOrientation = 0;
        this.mIsFullScreen = false;
        this.mTouchSensor = null;
        initView(context);
    }

    public CompanionView(Context context, AttributeSet attr) {
        super(context, attr);
        this.kMultitouchNone = 0;
        this.kMultitouchRaw = 1;
        this.kMultitouchGesture = 2;
        this.mSkipHeightFromTop = 0;
        this.mBoundHeight = 0;
        this.mBoundWidth = 0;
        this.mVisibleBoundWidth = 0;
        this.mVisibleBoundHeight = 0;
        this.mMultitouchMode = 2;
        this.mCurrentOrientation = 0;
        this.mIsFullScreen = false;
        this.mTouchSensor = null;
        initView(context);
    }

    private void initView(Context context) {
        this.mTouchSensor = new TouchSensor();
        this.mGestureListener = new GestureListener(context, this);
        this.mGestureDetector = new GestureDetector(context, this.mGestureListener, null, false);
        this.mScaleGestureDetector = new ScaleGestureDetector(context, this.mGestureListener);
        setWillNotDraw(false);
        setClickable(true);
        setEnabled(true);
        setFocusable(true);
        setFocusableInTouchMode(true);
    }

    public View returnThis() {
        return this;
    }

    @Override // android.view.View
    public void onWindowFocusChanged(boolean hasWindowFocus) {
    }

    @Override // android.view.View, android.view.KeyEvent.Callback
    public boolean onKeyDown(int keyCode, KeyEvent event) {
        return false;
    }

    @Override // android.view.View, android.view.KeyEvent.Callback
    public boolean onKeyUp(int keyCode, KeyEvent event) {
        return false;
    }

    @Override // android.view.View
    protected void onFocusChanged(boolean focused, int direction, Rect previouslyFocusedRect) {
        super.onFocusChanged(focused, direction, previouslyFocusedRect);
    }

    /* JADX WARN: Can't fix incorrect switch cases order, some code will duplicate */
    /* JADX WARN: Code duplicated, block: B:67:0x01e5  */
    /* JADX WARN: Code duplicated, block: B:94:0x027a  */
    @Override // android.view.View
    public boolean onTouchEvent(MotionEvent e) {
        boolean retVal = true;
        int actionCode = e.getAction() & 255;
        if (0 == 0 && this.mGestureListener != null) {
            if (actionCode == 5 || actionCode == 0) {
                for (int i = 0; i < e.getPointerCount(); i++) {
                    int pid = e.getPointerId(i);
                    this.mGestureListener.setDownTouchPoint(e.getX(i), e.getY(i), pid);
                }
            }
            if (actionCode == 0) {
                this.mGestureListener.mayStartNewTransformGesture();
            }
            if (actionCode == 5) {
                this.mGestureListener.setCouldBeTwoFingerTap(1);
                this.mGestureListener.setPrimaryPointOfTwoFingerTap(e.getX(0), e.getY(0), e.getPointerId(0));
                this.mGestureListener.setSecondaryPointOfTwoFingerTap(e.getX(1), e.getY(1), e.getPointerId(1));
            } else if (actionCode == 6 && this.mGestureListener.getCouldBeTwoFingerTap() == 1) {
                this.mGestureListener.setCouldBeTwoFingerTap(2);
            } else if (actionCode == 1 && this.mGestureListener.getCouldBeTwoFingerTap() == 2) {
                this.mGestureListener.setCouldBeTwoFingerTap(3);
            } else if (actionCode != 2) {
                this.mGestureListener.setCouldBeTwoFingerTap(0);
            }
        }
        int pointerCount = e.getPointerCount();
        boolean cancelAllTouch = false;
        for (int pointerIndex = 0; pointerIndex < pointerCount; pointerIndex++) {
            float xCoord = e.getX(pointerIndex);
            float yCoord = e.getY(pointerIndex) + this.mSkipHeightFromTop;
            int stage = 1;
            int action = e.getAction();
            int pointerId = e.getPointerId(pointerIndex);
            int metaState = e.getMetaState();
            if (Build.VERSION.SDK_INT >= 14) {
                metaState &= -234881025;
                int toolType = e.getToolType(pointerIndex);
                if (toolType == 4) {
                    metaState |= kTouchMetaStateIsEraser;
                } else if (toolType == 2) {
                    metaState |= kTouchMetaStateIsPen;
                }
                if ((e.getButtonState() & 2) != 0) {
                    metaState |= kTouchMetaStateSideButton1;
                }
            }
            if (cancelAllTouch) {
                action = 3;
                stage = 4;
            } else if (e.getPointerCount() == 1 || pointerId == e.getPointerId((65280 & action) >> 8)) {
                action &= 255;
                switch (action) {
                    case 0:
                    case 5:
                        stage = 2;
                        break;
                    case 1:
                    case 6:
                        stage = 4;
                        if (this.mGestureListener != null) {
                            this.mGestureListener.endTwoFingerGesture();
                            this.mGestureListener.setCheckForSwipe(true);
                        }
                        break;
                    case 2:
                    case 4:
                    default:
                        stage = 1;
                        break;
                    case 3:
                        cancelAllTouch = true;
                        stage = 4;
                        if (this.mGestureListener != null) {
                            this.mGestureListener.endTwoFingerGesture();
                            this.mGestureListener.setCheckForSwipe(true);
                        }
                        break;
                }
            }
            if (IsTouchEventHandlingAllowed(stage, xCoord, yCoord)) {
                float contactWidth = e.getSize(pointerIndex);
                boolean isPrimaryPoint = pointerId == 0;
                int historySize = e.getHistorySize();
                float[] history = new float[(historySize + 1) * 3];
                int recordIndex = 0;
                int historyIndex = 0;
                while (true) {
                    int recordIndex2 = recordIndex;
                    if (historyIndex < historySize) {
                        int recordIndex3 = recordIndex2 + 1;
                        history[recordIndex2] = e.getHistoricalX(pointerIndex, historyIndex);
                        int recordIndex4 = recordIndex3 + 1;
                        history[recordIndex3] = e.getHistoricalY(pointerIndex, historyIndex);
                        recordIndex = recordIndex4 + 1;
                        history[recordIndex4] = e.getHistoricalPressure(pointerIndex, historyIndex);
                        historyIndex++;
                    } else {
                        float pressure = e.getPressure(pointerIndex);
                        history[recordIndex2] = xCoord;
                        history[recordIndex2 + 1] = yCoord;
                        history[recordIndex2 + 2] = pressure;
                        int metaState2 = metaState & (-2);
                        if (stage != 1) {
                            if (action == 3) {
                                metaState2 |= 1;
                            }
                            TouchEventData touchEventData = new TouchEventData(stage, xCoord, yCoord, pressure, pointerId, contactWidth, contactWidth, isPrimaryPoint, null, metaState2);
                            this.mTouchSensor.dispatchEvent(touchEventData);
                        }
                        int moveAction = 0;
                        switch (stage) {
                            case 1:
                            case 2:
                                moveAction = 1;
                                break;
                        }
                        if (moveAction != 0) {
                            TouchEventData touchEventData2 = new TouchEventData(moveAction, xCoord, yCoord, pressure, pointerId, contactWidth, contactWidth, isPrimaryPoint, history, metaState2);
                            this.mTouchSensor.dispatchEvent(touchEventData2);
                        }
                    }
                }
            }
        }
        if (this.mScaleGestureDetector != null) {
            if (1 != 0) {
                try {
                    if (this.mScaleGestureDetector.onTouchEvent(e)) {
                        retVal = true;
                    } else {
                        retVal = false;
                    }
                } catch (Exception e2) {
                }
            } else {
                retVal = false;
            }
        }
        if (this.mGestureDetector != null) {
            return retVal && this.mGestureDetector.onTouchEvent(e);
        }
        return retVal;
    }

    public void onGestureListener(int gesturePhase, int gestureType, boolean isTransform, float locX, float locY, float scaleX, float scaleY, float rotation, float offsetX, float offsetY) {
        GestureEventData gestureEvent = new GestureEventData(gesturePhase, gestureType, isTransform, locX, locY, scaleX, scaleY, rotation, offsetX, offsetY);
        this.mTouchSensor.dispatchEvent(gestureEvent);
    }

    public TouchSensor getTouchSensor() {
        return this.mTouchSensor;
    }

    @Override // android.view.View
    protected void onSizeChanged(int width, int height, int oldWidth, int oldHeight) {
        super.onSizeChanged(width, height, oldWidth, oldHeight);
    }

    public void setMultitouchMode(int multitouchMode) {
        this.mMultitouchMode = multitouchMode;
    }

    public int getMultitouchMode() {
        return this.mMultitouchMode;
    }

    public boolean getIsFullScreen() {
        return this.mIsFullScreen;
    }

    public int getBoundWidth() {
        return this.mBoundWidth;
    }

    public int getBoundHeight() {
        return this.mBoundHeight;
    }

    public int getVisibleBoundWidth() {
        return this.mVisibleBoundWidth;
    }

    public int getVisibleBoundHeight() {
        return this.mVisibleBoundHeight;
    }

    public boolean IsLandScape() {
        return this.mCurrentOrientation == 2;
    }

    private boolean IsTouchEventHandlingAllowed(int stage, float xCoord, float yCoord) {
        return true;
    }

    public boolean IsTouchUpHandlingAllowed() {
        return true;
    }
}
