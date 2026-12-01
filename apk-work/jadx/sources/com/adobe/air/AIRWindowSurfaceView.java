package com.adobe.air;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Context;
import android.content.DialogInterface;
import android.content.res.Configuration;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.PixelFormat;
import android.graphics.Point;
import android.graphics.PorterDuff;
import android.graphics.PorterDuffXfermode;
import android.graphics.Rect;
import android.graphics.Region;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Message;
import android.os.ResultReceiver;
import android.provider.Settings;
import android.support.v4.view.ViewCompat;
import android.text.ClipboardManager;
import android.text.util.Linkify;
import android.util.DisplayMetrics;
import android.view.ContextMenu;
import android.view.Display;
import android.view.GestureDetector;
import android.view.KeyCharacterMap;
import android.view.KeyEvent;
import android.view.MenuItem;
import android.view.MotionEvent;
import android.view.ScaleGestureDetector;
import android.view.SurfaceHolder;
import android.view.SurfaceView;
import android.view.View;
import android.view.ViewConfiguration;
import android.view.Window;
import android.view.WindowManager;
import android.view.inputmethod.EditorInfo;
import android.view.inputmethod.ExtractedText;
import android.view.inputmethod.InputConnection;
import android.view.inputmethod.InputMethodManager;
import android.widget.RelativeLayout;
import android.widget.TextView;
import com.adobe.air.gestures.AIRGestureListener;
import com.adobe.air.utils.AIRLogger;
import com.adobe.air.utils.Utils;
import com.adobe.flashruntime.air.VideoViewAIR;
import com.adobe.flashruntime.shared.VideoView;
import com.google.android.gms.drive.DriveFile;
import com.google.android.gms.location.places.Place;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AIRWindowSurfaceView extends SurfaceView implements SurfaceHolder.Callback {
    static final int CURSOR_POS_END_DOCUMENT = 3;
    static final int CURSOR_POS_END_LINE = 1;
    static final int CURSOR_POS_START_DOCUMENT = 2;
    static final int CURSOR_POS_START_LINE = 0;
    static final int ID_COPY = 3;
    static final int ID_COPY_ALL = 4;
    static final int ID_CUT = 1;
    static final int ID_CUT_ALL = 2;
    static final int ID_PASTE = 5;
    static final int ID_SELECT_ALL = 0;
    static final int ID_START_SELECTING = 7;
    static final int ID_STOP_SELECTING = 8;
    static final int ID_SWITCH_INPUT_METHOD = 6;
    private static final String LOG_TAG = "AIRWindowSurfaceView";
    static final int LONG_PRESS_DELAY = 500;
    static final int MAX_MOVE_ACTION_ALLOWED = 4;
    static final int POST_TOUCH_MESSAGE_AFTER_DELAY = 0;
    private static final int kDefaultBitsPerPixel = 32;
    private static final int kMotionEventButtonSecondary = 2;
    private static final int kMotionEventToolTypeEraser = 4;
    private static final int kMotionEventToolTypeStylus = 2;
    private static final int kTouchActionBegin = 2;
    private static final int kTouchActionEnd = 4;
    private static final int kTouchActionHoverBegin = 16;
    private static final int kTouchActionHoverEnd = 32;
    private static final int kTouchActionHoverMove = 8;
    private static final int kTouchActionMove = 1;
    private static final int kTouchMetaStateIsEraser = 67108864;
    private static final int kTouchMetaStateIsPen = 33554432;
    private static final int kTouchMetaStateMask = 234881024;
    private static final int kTouchMetaStateSideButton1 = 134217728;
    private boolean inTouch;
    public final int kMultitouchGesture;
    public final int kMultitouchNone;
    public final int kMultitouchRaw;
    private final float kSampleSize;
    private AndroidActivityWrapper mActivityWrapper;
    private int mBoundHeight;
    private int mBoundWidth;
    private boolean mContextMenuVisible;
    private int mCurrentOrientation;
    private int mCurrentSurfaceFormat;
    private boolean mDispatchUserTriggeredSkDeactivate;
    private float mDownX;
    private float mDownY;
    private boolean mEatTouchRelease;
    protected FlashEGL mFlashEGL;
    private AndroidStageText mFocusedStageText;
    private AndroidWebView mFocusedWebView;
    private GestureDetector mGestureDetector;
    private AIRGestureListener mGestureListener;
    private boolean mHideSoftKeyboardOnWindowFocusChange;
    private boolean mHoverInProgress;
    private int mHoverMetaState;
    private HoverTimeoutHandler mHoverTimeoutHandler;
    private int mHt;
    private AndroidInputConnection mInputConnection;
    InputMethodReceiver mInputMethodReceiver;
    private boolean mIsFullScreen;
    private float mLastTouchedXCoord;
    private float mLastTouchedYCoord;
    private CheckLongPress mLongPressCheck;
    private boolean mMaliWorkaround;
    private MetaKeyState mMetaAltState;
    private MetaKeyState mMetaShiftState;
    private int mMultitouchMode;
    private boolean mNeedsCompositingSurface;
    private Paint mPaint;
    private Paint mPaintScaled;
    private AndroidStageText mResizedStageText;
    private AndroidWebView mResizedWebView;
    private ScaleGestureDetector mScaleGestureDetector;
    private int mScaledTouchSlop;
    private int mSkipHeightFromTop;
    private boolean mSurfaceChangedForSoftKeyboard;
    protected SurfaceHolder mSurfaceHolder;
    private boolean mSurfaceValid;
    private Rect mTextBoxBounds;
    private boolean mTrackBallPressed;
    private VideoView mVideoView;
    private int mVisibleBoundHeight;
    private int mVisibleBoundWidth;
    private int mWd;
    private boolean mWindowHasFocus;

    private enum MetaKeyState {
        INACTIVE,
        ACTIVE,
        PRESSED,
        LOCKED
    }

    private native void nativeCutText(boolean z);

    private native void nativeDeleteTextLine();

    /* JADX INFO: Access modifiers changed from: private */
    public native void nativeDispatchFullScreenEvent(boolean z);

    private native void nativeDispatchSelectionChangeEvent(boolean z);

    private native void nativeForceReDraw();

    private native int nativeGetMultitouchMode();

    private native String nativeGetSelectedText();

    private native int nativeGetSoftKeyboardType();

    private native Rect nativeGetTextBoxBounds();

    private native void nativeInsertText(String str);

    private native boolean nativeIsEditable();

    private native boolean nativeIsFullScreenInteractive();

    private native boolean nativeIsMultiLineTextField();

    private native boolean nativeIsPasswordField();

    private native boolean nativeIsTextFieldInSelectionMode();

    private native boolean nativeIsTextFieldSelectable();

    private native void nativeMoveCursor(int i);

    private native void nativeOnFormatChangeListener(int i);

    private native void nativeOnSizeChangedListener(int i, int i2, boolean z);

    private native boolean nativePerformWindowPanning(int i, int i2);

    private native void nativeSelectAllText();

    /* JADX INFO: Access modifiers changed from: private */
    public native void nativeSetKeyboardVisible(boolean z);

    private native void nativeSurfaceCreated();

    public native void nativeDispatchUserTriggeredSkDeactivateEvent();

    public native ExtractedText nativeGetTextContent();

    public native int nativeGetTextContentLength();

    public native boolean nativeIsTextSelected();

    public native boolean nativeOnDoubleClickListener(float f, float f2);

    public native boolean nativeOnKeyListener(int i, int i2, int i3, boolean z, boolean z2, boolean z3);

    public native void nativeShowOriginalRect();

    class HoverTimeoutHandler extends Handler {
        static final int INTERVAL = 500;
        private AIRWindowSurfaceView mAIRWindowSurfaceView;
        private long mLastMove;

        public HoverTimeoutHandler(AIRWindowSurfaceView airWindowSurfaceView) {
            this.mAIRWindowSurfaceView = airWindowSurfaceView;
        }

        @Override // android.os.Handler
        public void handleMessage(Message msg) {
            if (System.currentTimeMillis() - this.mLastMove >= 500) {
                AIRWindowSurfaceView.this.mHoverInProgress = false;
                TouchEventData touchEventData = new TouchEventData(32, this.mAIRWindowSurfaceView.mLastTouchedXCoord, this.mAIRWindowSurfaceView.mLastTouchedYCoord, 0.0f, 0, 0.0f, 0.0f, true, null, this.mAIRWindowSurfaceView.mHoverMetaState);
                Entrypoints.registerTouchCallback(0, touchEventData, null);
                return;
            }
            AIRWindowSurfaceView.this.mHoverTimeoutHandler.sendEmptyMessageDelayed(0, 500L);
        }

        public void setLastMove(long lastMove) {
            this.mLastMove = lastMove;
        }
    }

    public AIRWindowSurfaceView(Context context, AndroidActivityWrapper aActivityWrapper) {
        super(context);
        this.kMultitouchNone = 0;
        this.kMultitouchRaw = 1;
        this.kMultitouchGesture = 2;
        this.kSampleSize = 4.0f;
        this.mWd = 0;
        this.mHt = 0;
        this.mSurfaceValid = false;
        this.mSkipHeightFromTop = 0;
        this.mSurfaceHolder = null;
        this.mFlashEGL = null;
        this.mBoundHeight = 0;
        this.mBoundWidth = 0;
        this.mVisibleBoundWidth = 0;
        this.mVisibleBoundHeight = 0;
        this.mMultitouchMode = 0;
        this.mPaint = null;
        this.mPaintScaled = null;
        this.mMaliWorkaround = false;
        this.mHoverInProgress = false;
        this.mHoverMetaState = 0;
        this.mCurrentOrientation = 0;
        this.mEatTouchRelease = false;
        this.mContextMenuVisible = false;
        this.mLongPressCheck = null;
        this.mIsFullScreen = false;
        this.mSurfaceChangedForSoftKeyboard = false;
        this.mDispatchUserTriggeredSkDeactivate = true;
        this.mHideSoftKeyboardOnWindowFocusChange = false;
        this.mTrackBallPressed = false;
        this.mWindowHasFocus = true;
        this.mNeedsCompositingSurface = false;
        this.mCurrentSurfaceFormat = -1;
        this.mFocusedWebView = null;
        this.mResizedWebView = null;
        this.mFocusedStageText = null;
        this.mResizedStageText = null;
        this.inTouch = false;
        this.mMetaShiftState = MetaKeyState.INACTIVE;
        this.mMetaAltState = MetaKeyState.INACTIVE;
        this.mHoverTimeoutHandler = new HoverTimeoutHandler(this);
        this.mInputMethodReceiver = new InputMethodReceiver();
        this.mSurfaceHolder = getHolder();
        this.mActivityWrapper = aActivityWrapper;
        setSurfaceFormat(false);
        this.mGestureListener = new AIRGestureListener(context, this);
        this.mGestureDetector = new GestureDetector(context, this.mGestureListener, null, false);
        this.mScaleGestureDetector = new ScaleGestureDetector(context, this.mGestureListener);
        setWillNotDraw(false);
        setClickable(true);
        setEnabled(true);
        setFocusable(true);
        setFocusableInTouchMode(true);
        this.mScaledTouchSlop = ViewConfiguration.get(context).getScaledTouchSlop();
        this.mSurfaceHolder.addCallback(this);
        setZOrderMediaOverlay(true);
        this.mActivityWrapper.registerPlane(this, 3);
    }

    public AndroidActivityWrapper getActivityWrapper() {
        return this.mActivityWrapper;
    }

    public View returnThis() {
        return this;
    }

    @Override // android.view.View
    public void onWindowFocusChanged(boolean hasWindowFocus) {
        this.mWindowHasFocus = hasWindowFocus;
        if (this.mLongPressCheck != null) {
            removeCallbacks(this.mLongPressCheck);
        }
        if (this.mHideSoftKeyboardOnWindowFocusChange) {
            InputMethodManager imm = getInputMethodManager();
            if (imm != null) {
                imm.hideSoftInputFromWindow(getWindowToken(), 0);
            }
            this.mHideSoftKeyboardOnWindowFocusChange = false;
        }
        if (this.mIsFullScreen) {
            HideSystemUI();
        }
        if (hasWindowFocus) {
            this.mContextMenuVisible = false;
        }
    }

    @Override // android.view.View, android.view.KeyEvent.Callback
    public boolean onKeyDown(int keyCode, KeyEvent event) {
        boolean zNativeOnKeyListener = false;
        if (!AllowOSToHandleKeys(keyCode)) {
            int unichar = event.getUnicodeChar();
            if (this.mMetaShiftState == MetaKeyState.ACTIVE || this.mMetaShiftState == MetaKeyState.LOCKED || this.mMetaAltState == MetaKeyState.ACTIVE || this.mMetaAltState == MetaKeyState.LOCKED) {
                unichar = GetMetaKeyCharacter(event);
            }
            HandleMetaKeyAction(event);
            if (!this.mTrackBallPressed && this.mLongPressCheck != null) {
                removeCallbacks(this.mLongPressCheck);
            }
            if (this.mActivityWrapper.isApplicationLaunched() && !HandleShortCuts(keyCode, event)) {
                zNativeOnKeyListener = nativeOnKeyListener(event.getAction(), keyCode, unichar, event.isAltPressed(), event.isShiftPressed(), event.isSymPressed());
                if (this.mInputConnection != null) {
                    this.mInputConnection.updateIMEText();
                }
            }
        }
        return zNativeOnKeyListener;
    }

    @Override // android.view.View, android.view.KeyEvent.Callback
    public boolean onKeyUp(int keyCode, KeyEvent event) {
        if (AllowOSToHandleKeys(keyCode)) {
            return false;
        }
        int unichar = event.getUnicodeChar();
        if (this.mMetaShiftState == MetaKeyState.ACTIVE || this.mMetaShiftState == MetaKeyState.LOCKED || this.mMetaAltState == MetaKeyState.ACTIVE || this.mMetaAltState == MetaKeyState.LOCKED) {
            unichar = GetMetaKeyCharacter(event);
        }
        if (this.mLongPressCheck != null) {
            removeCallbacks(this.mLongPressCheck);
        }
        if (keyCode == 23) {
            this.mTrackBallPressed = false;
        }
        if (!this.mActivityWrapper.isApplicationLaunched()) {
            return false;
        }
        boolean val = nativeOnKeyListener(event.getAction(), keyCode, unichar, event.isAltPressed(), event.isShiftPressed(), event.isSymPressed());
        if (this.mInputConnection != null) {
            this.mInputConnection.updateIMEText();
        }
        if (!val && event.getKeyCode() == 4 && event.isTracking() && !event.isCanceled()) {
            this.mActivityWrapper.getActivity().moveTaskToBack(false);
            return true;
        }
        return val;
    }

    @Override // android.view.View
    public boolean onGenericMotionEvent(MotionEvent e) {
        if (e.getAction() == 9 || e.getAction() == 10 || e.getAction() == 7) {
            return onTouchEvent(e);
        }
        return false;
    }

    @Override // android.view.SurfaceView, android.view.View
    protected void onFocusChanged(boolean focused, int direction, Rect previouslyFocusedRect) {
        AIRLogger.d(LOG_TAG, "*** *** onFocusChanged: AIR");
        if (focused && this.mFocusedStageText != null && !this.inTouch) {
            this.mDispatchUserTriggeredSkDeactivate = true;
            forceSoftKeyboardDown();
        }
        super.onFocusChanged(focused, direction, previouslyFocusedRect);
    }

    /* JADX WARN: Can't fix incorrect switch cases order, some code will duplicate */
    /* JADX WARN: Code duplicated, block: B:135:0x038d  */
    @Override // android.view.View
    public boolean onTouchEvent(MotionEvent e) {
        RelativeLayout overlays;
        boolean retVal = true;
        this.inTouch = true;
        int actionCode = e.getAction() & 255;
        boolean isHoverEvent = actionCode == 9 || actionCode == 10 || actionCode == 7;
        if (!hasFocus() && !isHoverEvent && (overlays = this.mActivityWrapper.getOverlaysLayout(false)) != null && (this.mFocusedStageText == null || !this.mFocusedStageText.getPreventDefault())) {
            requestFocus();
            overlays.clearFocus();
            int count = overlays.getChildCount();
            for (int i = 0; i < count; i++) {
                View view = overlays.getChildAt(i);
                if (view != null) {
                    view.clearFocus();
                }
            }
        }
        if (actionCode == 5 || actionCode == 0) {
            for (int i2 = 0; i2 < e.getPointerCount(); i2++) {
                int pid = e.getPointerId(i2);
                this.mGestureListener.setDownTouchPoint(e.getX(i2), e.getY(i2), pid);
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
        if (this.mActivityWrapper.isApplicationLaunched()) {
            int pointerCount = e.getPointerCount();
            boolean cancelAllTouch = false;
            for (int pointerIndex = 0; pointerIndex < pointerCount; pointerIndex++) {
                float xCoord = e.getX(pointerIndex);
                float yCoord = e.getY(pointerIndex) + this.mSkipHeightFromTop;
                this.mLastTouchedXCoord = xCoord;
                this.mLastTouchedYCoord = yCoord;
                int stage = 1;
                int action = e.getAction();
                int pointerId = e.getPointerId(pointerIndex);
                boolean sendHoverBegin = false;
                int metaState = e.getMetaState();
                if (Build.VERSION.SDK_INT >= 14) {
                    metaState &= -234881025;
                    int toolType = e.getToolType(pointerIndex);
                    if (toolType == 4) {
                        metaState |= 67108864;
                    } else if (toolType == 2) {
                        metaState |= 33554432;
                    }
                    if ((e.getButtonState() & 2) != 0) {
                        metaState |= 134217728;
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
                            this.mGestureListener.endTwoFingerGesture();
                            this.mGestureListener.setCheckForSwipe(true);
                            break;
                        case 2:
                        case 4:
                        case 8:
                        default:
                            this.mHoverTimeoutHandler.setLastMove(System.currentTimeMillis());
                            stage = 1;
                            break;
                        case 3:
                            cancelAllTouch = true;
                            stage = 4;
                            this.mGestureListener.endTwoFingerGesture();
                            this.mGestureListener.setCheckForSwipe(true);
                            break;
                        case 7:
                            stage = 8;
                            if (Build.VERSION.SDK_INT < 14) {
                                this.mHoverTimeoutHandler.setLastMove(System.currentTimeMillis());
                                this.mHoverMetaState = metaState;
                                if (!this.mHoverInProgress) {
                                    this.mHoverTimeoutHandler.sendEmptyMessageDelayed(0, 500L);
                                    sendHoverBegin = true;
                                    this.mHoverInProgress = true;
                                }
                            }
                            break;
                        case 9:
                            stage = 16;
                            break;
                        case 10:
                            stage = 32;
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
                            int moveAction = 0;
                            switch (stage) {
                                case 1:
                                case 2:
                                    moveAction = 1;
                                    break;
                                case 8:
                                    moveAction = 8;
                                    if (Build.VERSION.SDK_INT < 14 && sendHoverBegin) {
                                        moveAction = 8 | 16;
                                    }
                                    break;
                            }
                            if (moveAction != 0) {
                                TouchEventData touchEventData = new TouchEventData(moveAction, xCoord, yCoord, pressure, pointerId, contactWidth, contactWidth, isPrimaryPoint, history, metaState2);
                                retVal = retVal && Entrypoints.registerTouchCallback(0, touchEventData, null);
                            }
                            if (stage != 8 && stage != 1) {
                                if (action == 3) {
                                    metaState2 |= 1;
                                }
                                TouchEventData touchEventData2 = new TouchEventData(stage, xCoord, yCoord, pressure, pointerId, contactWidth, contactWidth, isPrimaryPoint, null, metaState2);
                                retVal = retVal && Entrypoints.registerTouchCallback(0, touchEventData2, null);
                            }
                        }
                    }
                }
            }
        } else {
            retVal = false;
        }
        if (retVal) {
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
        boolean retVal2 = retVal && this.mGestureDetector.onTouchEvent(e);
        this.inTouch = false;
        return retVal2;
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

    @Override // android.view.SurfaceHolder.Callback
    public void surfaceCreated(SurfaceHolder holder) {
        this.mActivityWrapper.planeStepCascade();
        if (this.mIsFullScreen) {
            setFullScreen();
        }
        if (this.mActivityWrapper.isStarted() || this.mActivityWrapper.isResumed() || (Build.MANUFACTURER.equalsIgnoreCase("SAMSUNG") && Build.MODEL.equalsIgnoreCase("GT-I9300"))) {
            nativeSurfaceCreated();
        }
    }

    public static boolean hasNavBar(Activity activity, View rootView) {
        if (activity == null || rootView == null || Build.VERSION.SDK_INT < 17) {
            return true;
        }
        boolean hasMenuKey = ViewConfiguration.get(activity.getApplicationContext()).hasPermanentMenuKey();
        boolean hasBackKey = KeyCharacterMap.deviceHasKey(4);
        if (hasBackKey || hasMenuKey) {
            return true;
        }
        Display d = activity.getWindowManager().getDefaultDisplay();
        DisplayMetrics realDisplayMetrics = new DisplayMetrics();
        d.getRealMetrics(realDisplayMetrics);
        int viewHeight = rootView.getHeight();
        if (viewHeight == 0) {
            return true;
        }
        int realHeight = realDisplayMetrics.heightPixels;
        return realHeight != viewHeight;
    }

    @Override // android.view.SurfaceHolder.Callback
    public void surfaceChanged(SurfaceHolder holder, int format, int width, int height) {
        Activity main_activity = this.mActivityWrapper.getActivity();
        Display display = ((WindowManager) main_activity.getSystemService("window")).getDefaultDisplay();
        Point size = new Point();
        if (!hasNavBar(main_activity, getRootView()) && !hasStatusBar(main_activity.getWindow())) {
            HideSystemUI();
        }
        if ((this.mIsFullScreen || (!hasNavBar(main_activity, getRootView()) && !hasStatusBar(main_activity.getWindow()))) && Build.VERSION.SDK_INT >= 17) {
            display.getRealSize(size);
        } else {
            display.getSize(size);
        }
        this.mBoundHeight = size.y;
        this.mBoundWidth = size.x;
        this.mVisibleBoundHeight = height;
        this.mVisibleBoundWidth = width;
        nativeOnFormatChangeListener(format);
        if (!this.mSurfaceValid) {
            this.mSurfaceValid = true;
            this.mActivityWrapper.onSurfaceInitialized();
            setMultitouchMode(nativeGetMultitouchMode());
        }
        if (this.mSurfaceValid) {
            Configuration cfg = getResources().getConfiguration();
            int orientation = cfg.orientation;
            if (orientation == this.mCurrentOrientation) {
                if ((orientation == 1 || orientation == 2) && height < this.mHt) {
                    if (height != 0) {
                        int keyboardHeight = this.mHt - height;
                        if (nativePerformWindowPanning(orientation, keyboardHeight)) {
                            this.mSurfaceChangedForSoftKeyboard = true;
                            return;
                        }
                    } else {
                        return;
                    }
                }
            } else {
                showSoftKeyboard(false);
                nativeDispatchUserTriggeredSkDeactivateEvent();
                this.mDispatchUserTriggeredSkDeactivate = false;
            }
            boolean orientationChanged = this.mCurrentOrientation != orientation;
            this.mCurrentOrientation = orientation;
            this.mWd = width;
            this.mHt = height;
            nativeOnSizeChangedListener(this.mWd, this.mHt, orientationChanged);
            OrientationManager orientationManager = OrientationManager.getOrientationManager();
            if (orientationManager.mDispatchOrientationChangePending) {
                orientationManager.nativeOrientationChanged(orientationManager.mBeforeOrientation, orientationManager.mAfterOrientation);
                orientationManager.mDispatchOrientationChangePending = false;
            }
            nativeForceReDraw();
            forceSoftKeyboardDown();
        }
    }

    public void forceSoftKeyboardDown() {
        nativeShowOriginalRect();
        setScrollTo(0);
        if (this.mDispatchUserTriggeredSkDeactivate && this.mSurfaceChangedForSoftKeyboard) {
            nativeDispatchUserTriggeredSkDeactivateEvent();
        }
        nativeSetKeyboardVisible(false);
        this.mDispatchUserTriggeredSkDeactivate = true;
        this.mSurfaceChangedForSoftKeyboard = false;
    }

    public boolean isSurfaceValid() {
        return this.mSurfaceValid;
    }

    @Override // android.view.SurfaceHolder.Callback
    public void surfaceDestroyed(SurfaceHolder holder) {
        this.mSurfaceValid = false;
        if (this.mFlashEGL != null) {
            this.mFlashEGL.DestroyWindowSurface();
        }
        this.mActivityWrapper.onSurfaceDestroyed();
        this.mActivityWrapper.planeBreakCascade();
    }

    class InputMethodReceiver extends ResultReceiver {
        public InputMethodReceiver() {
            super(AIRWindowSurfaceView.this.getHandler());
        }

        @Override // android.os.ResultReceiver
        protected void onReceiveResult(int resultCode, Bundle resultData) {
            if (resultCode != 1 && resultCode != 3) {
                AIRWindowSurfaceView.this.nativeSetKeyboardVisible(true);
            } else {
                AIRWindowSurfaceView.this.nativeShowOriginalRect();
            }
        }
    }

    public void showSoftKeyboard(boolean show, View view) {
        AIRLogger.d(LOG_TAG, "showSoftKeyboard show: " + show);
        InputMethodManager imm = getInputMethodManager();
        if (!show) {
            if (this.mSurfaceChangedForSoftKeyboard) {
                this.mDispatchUserTriggeredSkDeactivate = false;
            }
            imm.hideSoftInputFromWindow(getWindowToken(), 0);
            if (this.mInputConnection != null) {
                this.mInputConnection.Reset();
            }
            nativeSetKeyboardVisible(false);
            return;
        }
        imm.showSoftInput(view, 0, this.mInputMethodReceiver);
    }

    public void showSoftKeyboard(boolean show) {
        showSoftKeyboard(show, this);
    }

    public void updateFocusedStageWebView(AndroidWebView webView, boolean focused) {
        if (focused) {
            this.mFocusedWebView = webView;
        } else if (this.mFocusedWebView == webView) {
            this.mFocusedWebView = null;
        }
    }

    public boolean isStageWebViewInFocus() {
        if (this.mFocusedWebView != null) {
            return this.mFocusedWebView.isInTextEditingMode();
        }
        return false;
    }

    public long panStageWebViewInFocus() {
        if (this.mFocusedWebView == null) {
            return 0L;
        }
        this.mResizedWebView = this.mFocusedWebView;
        return this.mFocusedWebView.updateViewBoundsWithKeyboard(this.mHt);
    }

    public void updateFocusedStageText(AndroidStageText stageText, boolean focused) {
        if (focused) {
            this.mFocusedStageText = stageText;
        } else if (this.mFocusedStageText == stageText) {
            this.mFocusedStageText = null;
        }
    }

    public boolean isStageTextInFocus() {
        return this.mFocusedStageText != null;
    }

    public long panStageTextInFocus() {
        if (this.mFocusedStageText == null) {
            return 0L;
        }
        this.mResizedStageText = this.mFocusedStageText;
        return this.mFocusedStageText.updateViewBoundsWithKeyboard(this.mHt);
    }

    private boolean IsIMEInFullScreen() {
        InputMethodManager imm = getInputMethodManager();
        return imm.isFullscreenMode();
    }

    public boolean setScrollTo(final int height) {
        this.mSkipHeightFromTop = height;
        final RelativeLayout overlays = this.mActivityWrapper.getOverlaysLayout(false);
        if (overlays != null) {
            post(new Runnable() { // from class: com.adobe.air.AIRWindowSurfaceView.1
                @Override // java.lang.Runnable
                public void run() {
                    if (height == 0 && AIRWindowSurfaceView.this.mResizedWebView != null) {
                        AIRWindowSurfaceView.this.mResizedWebView.resetGlobalBounds();
                        AIRWindowSurfaceView.this.mResizedWebView = null;
                    }
                    if (height == 0 && AIRWindowSurfaceView.this.mResizedStageText != null) {
                        AIRWindowSurfaceView.this.mResizedStageText.resetGlobalBounds();
                        AIRWindowSurfaceView.this.mResizedStageText = null;
                    }
                    overlays.setPadding(0, -height, 0, 0);
                    overlays.requestLayout();
                }
            });
            return true;
        }
        return true;
    }

    private void setSurfaceFormatImpl(boolean async, final int format) {
        if (async) {
            post(new Runnable() { // from class: com.adobe.air.AIRWindowSurfaceView.2
                @Override // java.lang.Runnable
                public void run() {
                    AIRWindowSurfaceView.this.mSurfaceHolder.setFormat(format);
                    AIRWindowSurfaceView.this.mCurrentSurfaceFormat = format;
                }
            });
        } else {
            this.mSurfaceHolder.setFormat(format);
            this.mCurrentSurfaceFormat = format;
        }
    }

    public void setSurfaceFormat(boolean async) {
        if (!this.mActivityWrapper.useRGB565()) {
            if (!this.mNeedsCompositingSurface && !this.mActivityWrapper.needsCompositingSurface()) {
                AndroidActivityWrapper androidActivityWrapper = this.mActivityWrapper;
                if (AndroidActivityWrapper.isGingerbread()) {
                    setSurfaceFormatImpl(async, 2);
                    return;
                }
            }
            setSurfaceFormatImpl(async, 1);
            return;
        }
        if (this.mNeedsCompositingSurface) {
            setSurfaceFormatImpl(async, 1);
        } else {
            setSurfaceFormatImpl(async, 4);
        }
    }

    public void setCompositingHint(boolean needsCompositingSurface) {
        this.mNeedsCompositingSurface = needsCompositingSurface;
        if (needsCompositingSurface && this.mCurrentSurfaceFormat == 1) {
            return;
        }
        if (needsCompositingSurface || this.mCurrentSurfaceFormat != 2) {
            setSurfaceFormat(true);
        }
    }

    protected void draw(int x, int y, int wd, int ht, Bitmap bm) {
        Canvas c2;
        if (this.mSurfaceValid) {
            Rect dst = new Rect(x, y, x + wd, y + ht);
            Rect intersection = dst;
            int skipHeight = this.mSkipHeightFromTop;
            if (skipHeight != 0) {
                Rect viewRect = new Rect(0, skipHeight, this.mWd, this.mHt);
                if (Rect.intersects(dst, viewRect)) {
                    intersection = new Rect(dst);
                    intersection.intersect(viewRect);
                    intersection.top -= skipHeight;
                    intersection.bottom -= skipHeight;
                    if (this.mIsFullScreen) {
                        Rect rem = new Rect(0, intersection.bottom, this.mWd, this.mHt);
                        intersection.union(rem);
                    }
                    c2 = this.mSurfaceHolder.lockCanvas(intersection);
                    if (!this.mIsFullScreen && intersection.bottom > this.mHt - skipHeight) {
                        intersection.bottom = this.mHt - skipHeight;
                    }
                } else {
                    return;
                }
            } else {
                c2 = this.mSurfaceHolder.lockCanvas(intersection);
            }
            try {
                synchronized (this.mSurfaceHolder) {
                    try {
                        c2.clipRect(intersection);
                        if (skipHeight != 0 && this.mIsFullScreen) {
                            c2.drawColor(ViewCompat.MEASURED_STATE_MASK);
                        }
                        if (this.mMaliWorkaround) {
                            this.mPaint = null;
                            c2.drawColor(0, PorterDuff.Mode.CLEAR);
                        } else if (this.mPaint == null && this.mCurrentSurfaceFormat != 4) {
                            this.mPaint = new Paint();
                            this.mPaint.setXfermode(new PorterDuffXfermode(PorterDuff.Mode.SRC));
                            this.mPaint.setFilterBitmap(false);
                        }
                        c2.drawBitmap(bm, 0.0f, -skipHeight, this.mPaint);
                    } catch (Throwable th) {
                        throw th;
                    }
                }
                if (c2 != null) {
                    this.mSurfaceHolder.unlockCanvasAndPost(c2);
                }
            } catch (Exception e) {
                if (c2 != null) {
                    this.mSurfaceHolder.unlockCanvasAndPost(c2);
                }
            } catch (Throwable th2) {
                if (c2 != null) {
                    this.mSurfaceHolder.unlockCanvasAndPost(c2);
                }
                throw th2;
            }
            if (this.mInputConnection != null) {
                this.mInputConnection.updateIMEText();
            }
        }
    }

    protected void drawScaled(int srcX, int srcY, int srcWd, int srcHt, Bitmap bm, int dstX, int dstY, int dstWd, int dstHt, boolean fullsc, int bgColor) {
        if (this.mSurfaceValid) {
            Canvas c2 = null;
            try {
                Rect dstRect = new Rect(dstX, dstY, dstX + dstWd, dstY + dstHt);
                Rect lockedDst = fullsc ? new Rect(0, 0, this.mWd, this.mHt) : new Rect(dstX, dstY, dstX + dstWd, dstY + dstHt);
                if (this.mSkipHeightFromTop != 0) {
                    int skipHeight = this.mSkipHeightFromTop;
                    Rect viewRect = new Rect(0, skipHeight, this.mWd, this.mHt);
                    if (!Rect.intersects(dstRect, viewRect)) {
                        if (0 != 0) {
                            this.mSurfaceHolder.unlockCanvasAndPost(null);
                            return;
                        }
                        return;
                    }
                    Rect intersection = new Rect(dstRect);
                    intersection.intersect(viewRect);
                    intersection.top -= skipHeight;
                    intersection.bottom -= skipHeight;
                    dstRect = intersection;
                    if (!fullsc) {
                        lockedDst = intersection;
                    }
                    if (!fullsc && intersection.bottom > this.mHt - skipHeight) {
                        intersection.bottom = this.mHt - skipHeight;
                    }
                }
                Rect srcRect = new Rect(srcX, srcY, srcX + srcWd, srcY + srcHt);
                c2 = this.mSurfaceHolder.lockCanvas(lockedDst);
                synchronized (this.mSurfaceHolder) {
                    if (fullsc) {
                        try {
                            c2.drawRGB(Color.red(bgColor), Color.green(bgColor), Color.blue(bgColor));
                        } catch (Throwable th) {
                            throw th;
                        }
                    }
                    if (this.mMaliWorkaround) {
                        this.mPaint = null;
                        c2.drawColor(0, PorterDuff.Mode.CLEAR);
                    } else if (this.mPaintScaled == null && this.mCurrentSurfaceFormat != 4) {
                        this.mPaintScaled = new Paint();
                        this.mPaintScaled.setXfermode(new PorterDuffXfermode(PorterDuff.Mode.SRC));
                    }
                    c2.drawBitmap(bm, srcRect, dstRect, this.mPaintScaled);
                }
                if (c2 != null) {
                    this.mSurfaceHolder.unlockCanvasAndPost(c2);
                }
            } catch (Exception e) {
                if (c2 != null) {
                    this.mSurfaceHolder.unlockCanvasAndPost(c2);
                }
            } catch (Throwable th2) {
                if (c2 != null) {
                    this.mSurfaceHolder.unlockCanvasAndPost(c2);
                }
                throw th2;
            }
            if (this.mInputConnection != null) {
                this.mInputConnection.updateIMEText();
            }
        }
    }

    public void drawBitmap(int srcX, int srcY, int srcWd, int srcHt, Bitmap bm) {
        draw(srcX, srcY, srcWd, srcHt, bm);
    }

    public void drawBitmap(int srcX, int srcY, int srcWd, int srcHt, Bitmap bm, int dstX, int dstY, int dstWd, int dstHt, boolean fullsc, int bgColor) {
        drawScaled(srcX, srcY, srcWd, srcHt, bm, dstX, dstY, dstWd, dstHt, fullsc, bgColor);
    }

    public boolean getIsFullScreen() {
        return this.mIsFullScreen;
    }

    private static boolean supportsSystemUiVisibilityAPI() {
        int currentapiVersion = Build.VERSION.SDK_INT;
        return currentapiVersion >= 11;
    }

    private static boolean supportsSystemUiFlags() {
        int currentapiVersion = Build.VERSION.SDK_INT;
        return currentapiVersion >= 14;
    }

    private boolean hasStatusBar(Window window) {
        Rect visibleRect = new Rect();
        window.getDecorView().getWindowVisibleDisplayFrame(visibleRect);
        return visibleRect.top > 0;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void HideSystemUI() {
        if (supportsSystemUiVisibilityAPI()) {
            DoSetOnSystemUiVisibilityChangeListener();
            if (supportsSystemUiFlags()) {
            }
            if (Build.VERSION.SDK_INT >= 19) {
                setSystemUiVisibility(5895);
            }
        }
    }

    private void DoSetOnSystemUiVisibilityChangeListener() {
        setOnSystemUiVisibilityChangeListener(new View.OnSystemUiVisibilityChangeListener() { // from class: com.adobe.air.AIRWindowSurfaceView.3
            @Override // android.view.View.OnSystemUiVisibilityChangeListener
            public void onSystemUiVisibilityChange(int visibility) {
                this.setOnSystemUiVisibilityChangeListener(null);
                if (this.getIsFullScreen()) {
                    AIRWindowSurfaceView.this.HideSystemUI();
                    this.nativeDispatchFullScreenEvent(true);
                } else {
                    this.nativeDispatchFullScreenEvent(false);
                }
            }
        });
    }

    public void setFullScreen() {
        if (!this.mIsFullScreen) {
            this.mIsFullScreen = true;
            this.mActivityWrapper.setIsFullScreen(this.mIsFullScreen);
            if (supportsSystemUiVisibilityAPI()) {
                DoSetOnSystemUiVisibilityChangeListener();
                HideSystemUI();
            }
            this.mActivityWrapper.planeBreakCascade();
        }
        Activity main_activity = this.mActivityWrapper.getActivity();
        if (main_activity != null) {
            Window main_window = main_activity.getWindow();
            if (Build.MANUFACTURER.equalsIgnoreCase("SAMSUNG") || !supportsSystemUiVisibilityAPI() || hasStatusBar(main_window)) {
                main_window.setFlags(1024, 1024);
            }
        }
    }

    public void clearFullScreen() {
        this.mIsFullScreen = false;
        this.mActivityWrapper.setIsFullScreen(this.mIsFullScreen);
        if (supportsSystemUiVisibilityAPI()) {
            if (supportsSystemUiFlags()) {
            }
            DoSetOnSystemUiVisibilityChangeListener();
            setSystemUiVisibility(0);
        }
        Activity main_activity = this.mActivityWrapper.getActivity();
        if (main_activity != null) {
            Window main_window = main_activity.getWindow();
            main_window.clearFlags(1024);
        }
        this.mActivityWrapper.planeBreakCascade();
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

    public int getColorDepth() {
        if (this.mCurrentSurfaceFormat == 4) {
            return 16;
        }
        Activity main_activity = this.mActivityWrapper.getActivity();
        if (main_activity == null) {
            return 32;
        }
        Display display = ((WindowManager) main_activity.getSystemService("window")).getDefaultDisplay();
        PixelFormat info = new PixelFormat();
        PixelFormat.getPixelFormatInfo(display.getPixelFormat(), info);
        int retval = info.bitsPerPixel;
        return retval;
    }

    public int getAppSpecifiedPixelFormat() {
        return this.mActivityWrapper.useRGB565() ? 16 : 32;
    }

    public void showActionScript2Warning() {
        Activity main_activity = this.mActivityWrapper.getActivity();
        if (main_activity != null) {
            AlertDialog.Builder errorDialog = new AlertDialog.Builder(main_activity);
            TextView text = new TextView(main_activity);
            text.setText("Your application is attempting to run ActionScript2.0, which is not supported on smart phone profile. \nSee the Adobe Developer Connection for more info www.adobe.com/devnet");
            Linkify.addLinks(text, 1);
            errorDialog.setView(text);
            errorDialog.setTitle("Action Script 2.0");
            errorDialog.setNeutralButton("OK", new DialogInterface.OnClickListener() { // from class: com.adobe.air.AIRWindowSurfaceView.4
                @Override // android.content.DialogInterface.OnClickListener
                public void onClick(DialogInterface dialog, int whichButton) {
                }
            });
            errorDialog.show();
        }
    }

    public boolean IsLandScape() {
        return this.mCurrentOrientation == 2;
    }

    @Override // android.view.View
    public boolean onCheckIsTextEditor() {
        return true;
    }

    @Override // android.view.View
    public InputConnection onCreateInputConnection(EditorInfo outAttrs) {
        if (this.mActivityWrapper.isApplicationLaunched() && nativeIsEditable()) {
            outAttrs.imeOptions |= 1073741824;
            outAttrs.imeOptions |= DriveFile.MODE_READ_ONLY;
            outAttrs.imeOptions |= 6;
            int keyboard = nativeGetSoftKeyboardType();
            outAttrs.inputType |= 1;
            switch (keyboard) {
                case 2:
                    outAttrs.inputType = 17;
                    break;
                case 3:
                    outAttrs.inputType = 2;
                    break;
                case 4:
                    outAttrs.inputType = 1;
                    break;
                case 5:
                    outAttrs.inputType = 33;
                    break;
                case 6:
                    outAttrs.inputType = 3;
                    break;
                case 7:
                    outAttrs.inputType = 8194;
                    break;
            }
            if (nativeIsPasswordField()) {
                outAttrs.inputType |= 128;
            }
            if (nativeIsMultiLineTextField()) {
                outAttrs.inputType |= 131072;
            }
            this.mInputConnection = new AndroidInputConnection(this);
            outAttrs.initialSelStart = -1;
            outAttrs.initialSelEnd = -1;
            outAttrs.initialCapsMode = 0;
        } else {
            this.mInputConnection = null;
            outAttrs.imeOptions = DriveFile.MODE_READ_ONLY;
        }
        return this.mInputConnection;
    }

    public void RestartInput() {
        this.mMetaShiftState = MetaKeyState.INACTIVE;
        this.mMetaAltState = MetaKeyState.INACTIVE;
        InputMethodManager imm = getInputMethodManager();
        if (imm != null) {
            imm.restartInput(this);
        }
        if (this.mInputConnection != null) {
            this.mInputConnection.Reset();
        }
    }

    public InputMethodManager getInputMethodManager() {
        InputMethodManager imm = (InputMethodManager) getContext().getSystemService("input_method");
        return imm;
    }

    @Override // android.view.View
    public boolean performLongClick() {
        Rect bounds;
        if (!this.mWindowHasFocus || (bounds = nativeGetTextBoxBounds()) == null) {
            return false;
        }
        if ((this.mLastTouchedXCoord <= bounds.left || this.mLastTouchedXCoord >= bounds.right || this.mLastTouchedYCoord <= bounds.top || this.mLastTouchedYCoord >= bounds.bottom) && !this.mTrackBallPressed) {
            return false;
        }
        this.mTrackBallPressed = false;
        return super.performLongClick();
    }

    @Override // android.view.View
    protected void onCreateContextMenu(ContextMenu menu) {
        super.onCreateContextMenu(menu);
        if (!this.mIsFullScreen || nativeIsFullScreenInteractive()) {
            ClipboardManager clip = (ClipboardManager) getContext().getSystemService("clipboard");
            MenuHandler handler = new MenuHandler();
            boolean isEditable = nativeIsEditable();
            boolean isSelectable = nativeIsTextFieldSelectable();
            if (isSelectable || isEditable) {
                if (isSelectable) {
                    boolean textPresent = nativeGetTextContentLength() > 0;
                    if (textPresent) {
                        menu.add(0, 0, 0, AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_SELECT_ALL)).setOnMenuItemClickListener(handler).setAlphabeticShortcut('a');
                        if (nativeIsTextFieldInSelectionMode()) {
                            menu.add(0, 8, 0, AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_STOP_SELECTING_TEXT)).setOnMenuItemClickListener(handler);
                        } else {
                            menu.add(0, 7, 0, AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_SELECT_TEXT)).setOnMenuItemClickListener(handler);
                        }
                    }
                    if (!nativeIsPasswordField() && textPresent) {
                        boolean isTextSelected = nativeIsTextSelected();
                        if (isEditable) {
                            if (isTextSelected) {
                                menu.add(0, 1, 0, AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_CUT_STRING)).setOnMenuItemClickListener(handler).setAlphabeticShortcut('x');
                            } else {
                                menu.add(0, 2, 0, AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_CUT_ALL_STRING)).setOnMenuItemClickListener(handler);
                            }
                        }
                        if (isTextSelected) {
                            menu.add(0, 3, 0, AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_COPY_STRING)).setOnMenuItemClickListener(handler).setAlphabeticShortcut('c');
                        } else {
                            menu.add(0, 4, 0, AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_COPY_ALL_STRING)).setOnMenuItemClickListener(handler);
                        }
                    }
                }
                if (isEditable) {
                    if (clip != null && clip.hasText()) {
                        menu.add(0, 5, 0, AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_PASTE_STRING)).setOnMenuItemClickListener(handler).setAlphabeticShortcut('v');
                    }
                    menu.add(0, 6, 0, AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_INPUT_METHOD_STRING)).setOnMenuItemClickListener(handler);
                }
                this.mEatTouchRelease = true;
                this.mContextMenuVisible = true;
                menu.setHeaderTitle(AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_CONTEXT_MENU_TITLE_STRING));
            }
        }
    }

    private void postCheckLongPress() {
        if (this.mLongPressCheck == null) {
            this.mLongPressCheck = new CheckLongPress();
        }
        postDelayed(this.mLongPressCheck, 500L);
    }

    class CheckLongPress implements Runnable {
        CheckLongPress() {
        }

        @Override // java.lang.Runnable
        public void run() {
            AIRWindowSurfaceView.this.performLongClick();
        }
    }

    private class MenuHandler implements MenuItem.OnMenuItemClickListener {
        private MenuHandler() {
        }

        @Override // android.view.MenuItem.OnMenuItemClickListener
        public boolean onMenuItemClick(MenuItem item) {
            return AIRWindowSurfaceView.this.onTextBoxContextMenuItem(item.getItemId());
        }
    }

    public boolean onTextBoxContextMenuItem(int id) {
        ClipboardManager clip = (ClipboardManager) getContext().getSystemService("clipboard");
        switch (id) {
            case 0:
                nativeSelectAllText();
                break;
            case 1:
                String cutPortion = nativeGetSelectedText();
                if (cutPortion != null) {
                    nativeCutText(false);
                    if (nativeIsPasswordField()) {
                        cutPortion = Utils.ReplaceTextContentWithStars(cutPortion);
                    }
                    clip.setText(cutPortion);
                }
                SetSelectionMode(false);
                break;
            case 2:
                CharSequence cutAll = nativeGetTextContent().text;
                if (cutAll != null) {
                    nativeCutText(true);
                    if (nativeIsPasswordField()) {
                        cutAll = Utils.ReplaceTextContentWithStars(cutAll.toString());
                    }
                    clip.setText(cutAll);
                }
                break;
            case 3:
                String copy = nativeGetSelectedText();
                if (copy != null) {
                    if (nativeIsPasswordField()) {
                        copy = Utils.ReplaceTextContentWithStars(copy);
                    }
                    clip.setText(copy);
                }
                SetSelectionMode(false);
                break;
            case 4:
                CharSequence copyAll = nativeGetTextContent().text;
                if (copyAll != null) {
                    if (nativeIsPasswordField()) {
                        copyAll = Utils.ReplaceTextContentWithStars(copyAll.toString());
                    }
                    clip.setText(copyAll);
                }
                break;
            case 5:
                CharSequence toPaste = clip.getText();
                if (toPaste != null) {
                    nativeInsertText(toPaste.toString());
                }
                SetSelectionMode(false);
                break;
            case 6:
                InputMethodManager imm = getInputMethodManager();
                if (imm != null) {
                    imm.showInputMethodPicker();
                }
                break;
            case 7:
                SetSelectionMode(true);
                break;
            case 8:
                SetSelectionMode(false);
                break;
            default:
                return false;
        }
        if (this.mInputConnection != null) {
            this.mInputConnection.updateIMEText();
        }
        return true;
    }

    private boolean IsTouchEventHandlingAllowed(int stage, float xCoord, float yCoord) {
        boolean bIsPointInTextBox = IsPointInTextBox(xCoord, yCoord, stage);
        if (stage == 2) {
            this.mDownX = xCoord;
            this.mDownY = yCoord;
            this.mEatTouchRelease = false;
            if (!bIsPointInTextBox) {
                return true;
            }
            postCheckLongPress();
            return true;
        }
        if (stage == 1) {
            if (!bIsPointInTextBox) {
                return true;
            }
            if (IsTouchMove(xCoord, yCoord)) {
                if (this.mLongPressCheck == null) {
                    return true;
                }
                removeCallbacks(this.mLongPressCheck);
                return true;
            }
            return false;
        }
        if (stage != 4 || this.mLongPressCheck == null) {
            return true;
        }
        removeCallbacks(this.mLongPressCheck);
        return true;
    }

    private boolean IsTouchMove(float x, float y) {
        float scrollX = this.mDownX - x;
        float scrollY = this.mDownY - y;
        float dist = (float) Math.sqrt((scrollX * scrollX) + (scrollY * scrollY));
        return dist >= ((float) this.mScaledTouchSlop);
    }

    private boolean IsPointInTextBox(float x, float y, int stage) {
        boolean bIsPointInTextBox;
        if (stage == 2) {
            this.mTextBoxBounds = nativeGetTextBoxBounds();
        }
        if (this.mTextBoxBounds != null && ((int) x) > this.mTextBoxBounds.left && ((int) x) < this.mTextBoxBounds.right && ((int) y) > this.mTextBoxBounds.top && ((int) y) < this.mTextBoxBounds.bottom) {
            bIsPointInTextBox = true;
        } else {
            bIsPointInTextBox = false;
        }
        if (stage == 4) {
            this.mTextBoxBounds = null;
        }
        return bIsPointInTextBox;
    }

    private void HandleMetaKeyAction(KeyEvent event) {
        switch (event.getKeyCode()) {
            case Place.TYPE_LOCAL_GOVERNMENT_OFFICE /* 57 */:
            case Place.TYPE_LOCKSMITH /* 58 */:
                if (event.getRepeatCount() == 0) {
                    this.mMetaAltState = GetMetaKeyState(this.mMetaAltState, event.isAltPressed(), false);
                }
                break;
            case Place.TYPE_LODGING /* 59 */:
            case Place.TYPE_MEAL_DELIVERY /* 60 */:
                if (event.getRepeatCount() == 0) {
                    this.mMetaShiftState = GetMetaKeyState(this.mMetaShiftState, event.isShiftPressed(), false);
                }
                break;
            default:
                this.mMetaShiftState = GetMetaKeyState(this.mMetaShiftState, event.isShiftPressed(), true);
                this.mMetaAltState = GetMetaKeyState(this.mMetaAltState, event.isAltPressed(), true);
                break;
        }
    }

    private MetaKeyState GetMetaKeyState(MetaKeyState curState, boolean isPressed, boolean isNormalKey) {
        if (isNormalKey) {
            switch (curState) {
                case INACTIVE:
                case PRESSED:
                    return isPressed ? MetaKeyState.PRESSED : MetaKeyState.INACTIVE;
                case ACTIVE:
                    return isPressed ? MetaKeyState.PRESSED : MetaKeyState.INACTIVE;
                case LOCKED:
                    return MetaKeyState.LOCKED;
                default:
                    return MetaKeyState.INACTIVE;
            }
        }
        if (isPressed) {
            switch (curState) {
                case INACTIVE:
                case PRESSED:
                    return MetaKeyState.ACTIVE;
                case ACTIVE:
                    return MetaKeyState.LOCKED;
                default:
                    return MetaKeyState.INACTIVE;
            }
        }
        return MetaKeyState.INACTIVE;
    }

    int GetMetaKeyCharacter(KeyEvent event) {
        int state = 0;
        if (this.mMetaShiftState == MetaKeyState.LOCKED || this.mMetaShiftState == MetaKeyState.ACTIVE) {
            state = 0 | 1;
        }
        if (this.mMetaAltState == MetaKeyState.LOCKED || this.mMetaAltState == MetaKeyState.ACTIVE) {
            state |= 2;
        }
        return event.getUnicodeChar(state);
    }

    private boolean AllowOSToHandleKeys(int keyCode) {
        switch (keyCode) {
            case 24:
            case 25:
            case 26:
                return true;
            default:
                return false;
        }
    }

    public void HideSoftKeyboardOnWindowFocusChange() {
        this.mHideSoftKeyboardOnWindowFocusChange = true;
    }

    private boolean HandleShortCuts(int keyCode, KeyEvent event) {
        if (keyCode == 23) {
            if (this.mTrackBallPressed || this.mContextMenuVisible) {
                return true;
            }
            this.mTrackBallPressed = true;
            postCheckLongPress();
            return false;
        }
        if (!event.isAltPressed()) {
            return false;
        }
        switch (keyCode) {
            case 19:
                nativeMoveCursor(2);
                return true;
            case 20:
                nativeMoveCursor(3);
                return true;
            case 21:
                nativeMoveCursor(0);
                return true;
            case 22:
                nativeMoveCursor(1);
                return true;
            case Place.TYPE_NIGHT_CLUB /* 67 */:
                nativeDeleteTextLine();
                return true;
            default:
                return false;
        }
    }

    public void setInputConnection(AndroidInputConnection ic) {
        this.mInputConnection = ic;
    }

    public void setFlashEGL(FlashEGL egl) {
        this.mFlashEGL = egl;
    }

    public boolean IsPasswordVisibleSettingEnabled() {
        try {
            return Settings.System.getInt(getContext().getContentResolver(), "show_password") == 1;
        } catch (Exception e) {
            return false;
        }
    }

    public boolean IsTouchUpHandlingAllowed() {
        return !this.mEatTouchRelease;
    }

    public void SetSelectionMode(boolean mode) {
        nativeDispatchSelectionChangeEvent(mode);
    }

    @Override // android.view.View
    public boolean onKeyPreIme(int keyCode, KeyEvent event) {
        if (keyCode == 4 && event.getAction() == 0) {
            DispatchSoftKeyboardEventOnBackKey();
            return false;
        }
        return false;
    }

    public void DispatchSoftKeyboardEventOnBackKey() {
        if ((this.mIsFullScreen && !this.mSurfaceChangedForSoftKeyboard) || this.mFlashEGL != null || IsIMEInFullScreen() || (!this.mSurfaceChangedForSoftKeyboard && !nativeIsEditable())) {
            nativeDispatchUserTriggeredSkDeactivateEvent();
            if (!this.mSurfaceChangedForSoftKeyboard && !nativeIsEditable()) {
                nativeShowOriginalRect();
            }
        }
        if (this.mIsFullScreen) {
            HideSystemUI();
        }
    }

    public boolean IsSurfaceChangedForSoftKeyboard() {
        return this.mSurfaceChangedForSoftKeyboard;
    }

    public int getKeyboardHeight() {
        return this.mHt - getVisibleBoundHeight();
    }

    public void SetSurfaceChangedForSoftKeyboard(boolean val) {
        this.mSurfaceChangedForSoftKeyboard = val;
    }

    public VideoView getVideoView() {
        if (this.mVideoView == null) {
            VideoViewAIR icsvv = new VideoViewAIR(getContext(), this.mActivityWrapper);
            this.mVideoView = icsvv;
        }
        return this.mVideoView;
    }

    @Override // android.view.SurfaceView, android.view.View
    public boolean gatherTransparentRegion(Region region) {
        int[] origin = new int[2];
        getLocationInWindow(origin);
        region.op(origin[0], origin[1], this.mVisibleBoundWidth, this.mVisibleBoundHeight, Region.Op.REPLACE);
        return false;
    }
}
