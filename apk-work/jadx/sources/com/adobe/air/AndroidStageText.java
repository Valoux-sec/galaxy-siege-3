package com.adobe.air;

import android.content.Context;
import android.content.res.Configuration;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Rect;
import android.graphics.Typeface;
import android.graphics.drawable.ShapeDrawable;
import android.graphics.drawable.shapes.RectShape;
import android.graphics.drawable.shapes.Shape;
import android.os.Build;
import android.support.v4.view.ViewCompat;
import android.text.InputFilter;
import android.text.SpannableString;
import android.text.Spanned;
import android.text.TextUtils;
import android.text.method.KeyListener;
import android.text.method.PasswordTransformationMethod;
import android.text.method.SingleLineTransformationMethod;
import android.util.AttributeSet;
import android.view.ActionMode;
import android.view.ContextMenu;
import android.view.KeyEvent;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewGroup;
import android.widget.EditText;
import android.widget.RelativeLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import com.google.android.gms.location.places.Place;
import java.io.IOException;
import java.util.HashMap;
import java.util.Map;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AndroidStageText implements AndroidActivityWrapper.StateChangeCallback {
    private static final int ALIGN_Center = 2;
    private static final int ALIGN_End = 5;
    private static final int ALIGN_Justify = 3;
    private static final int ALIGN_Left = 0;
    private static final int ALIGN_Right = 1;
    private static final int ALIGN_Start = 4;
    private static final int AUTO_CAP_All = 3;
    private static final int AUTO_CAP_None = 0;
    private static final int AUTO_CAP_Sentence = 2;
    private static final int AUTO_CAP_Word = 1;
    private static final int FOCUS_DOWN = 3;
    private static final int FOCUS_NONE = 1;
    private static final int FOCUS_UP = 2;
    private static final int KEYBOARDTYPE_Contact = 4;
    private static final int KEYBOARDTYPE_DecimalPad = 7;
    private static final int KEYBOARDTYPE_Default = 0;
    private static final int KEYBOARDTYPE_Email = 5;
    private static final int KEYBOARDTYPE_Number = 3;
    private static final int KEYBOARDTYPE_Phone = 6;
    private static final int KEYBOARDTYPE_Punctuation = 1;
    private static final int KEYBOARDTYPE_Url = 2;
    private static final String LOG_TAG = "AndroidStageText";
    private static final int RETURN_KEY_Default = 0;
    private static final int RETURN_KEY_Done = 1;
    private static final int RETURN_KEY_Go = 2;
    private static final int RETURN_KEY_Next = 3;
    private static final int RETURN_KEY_Search = 4;
    private AIRWindowSurfaceView mAIRSurface;
    private BackgroundBorderDrawable mBBDrawable;
    private boolean mDisplayAsPassword;
    private String mFont;
    private int mFontSize;
    private RelativeLayout mLayout;
    private boolean mMultiline;
    private KeyListener mSavedKeyListener;
    private AndroidStageTextEditText mTextView;
    private static Map<String, Typeface> FontMap = new HashMap();
    private static boolean MapCreate = false;
    private boolean enterKeyDispatched = false;
    private ViewGroup mClip = null;
    private int mKeyboardType = 0;
    private int mAutoCapitalize = 0;
    private int mReturnKeyLabel = 0;
    private boolean mAutoCorrect = false;
    private boolean mBold = false;
    private boolean mItalic = false;
    private boolean mEditable = true;
    private boolean mDisableInteraction = false;
    private int mAlign = 4;
    private int mTextColor = ViewCompat.MEASURED_STATE_MASK;
    private int mBackgroundColor = -1;
    private int mBorderColor = ViewCompat.MEASURED_STATE_MASK;
    private int mMaxChars = 0;
    private String mRestrict = null;
    private String mLocale = null;
    private boolean mPreventDefault = false;
    private Rect mBounds = new Rect();
    private Rect mViewBounds = null;
    private Rect mClipBounds = null;
    private Rect mGlobalBounds = new Rect();
    private boolean mMenuInvoked = false;
    private boolean mSelectionChanged = false;
    private boolean mInContentMenu = false;
    private boolean mNotifyLayoutComplete = false;
    private double mScaleFactor = 1.0d;
    private long mInternalReference = 0;
    private Context mContext = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity();
    private AndroidStageTextImpl mView = new AndroidStageTextImpl(this.mContext);

    /* JADX INFO: Access modifiers changed from: private */
    public native void dispatchChangeEvent(long j);

    /* JADX INFO: Access modifiers changed from: private */
    public native void dispatchCompleteEvent(long j);

    /* JADX INFO: Access modifiers changed from: private */
    public native void dispatchFocusIn(long j, int i);

    private native void dispatchFocusOut(long j, int i);

    /* JADX INFO: Access modifiers changed from: private */
    public native boolean handleKeyEvent(long j, int i, int i2);

    /* JADX INFO: Access modifiers changed from: private */
    public native void invokeSoftKeyboard(long j);

    public class BackgroundBorderDrawable extends ShapeDrawable {
        public int mBkgColor;
        public Paint mBkgPaint;
        public int mBorderColor;
        public boolean mHaveBkg;
        public boolean mHaveBorder;

        public BackgroundBorderDrawable() {
            this.mHaveBorder = false;
            this.mHaveBkg = false;
            this.mBkgColor = -1;
            this.mBorderColor = ViewCompat.MEASURED_STATE_MASK;
            init();
        }

        public BackgroundBorderDrawable(Shape s) {
            super(s);
            this.mHaveBorder = false;
            this.mHaveBkg = false;
            this.mBkgColor = -1;
            this.mBorderColor = ViewCompat.MEASURED_STATE_MASK;
            init();
        }

        @Override // android.graphics.drawable.ShapeDrawable
        protected void onDraw(Shape shape, Canvas canvas, Paint paint) {
            if (this.mHaveBkg) {
                canvas.drawRect(getBounds(), this.mBkgPaint);
            }
            if (this.mHaveBorder) {
                super.onDraw(shape, canvas, paint);
            }
        }

        private void init() {
            this.mBkgPaint = new Paint(getPaint());
            this.mBkgPaint.setStyle(Paint.Style.FILL);
            this.mBkgPaint.setColor(this.mBkgColor);
            getPaint().setStyle(Paint.Style.STROKE);
            getPaint().setStrokeWidth(3.0f);
            getPaint().setColor(this.mBorderColor);
        }

        public void setBkgColor(int c2) {
            this.mBkgColor = c2;
            this.mBkgPaint.setColor(c2);
        }

        public void setBorderColor(int c2) {
            this.mBorderColor = c2;
            getPaint().setColor(c2);
        }
    }

    public class AndroidStageTextImpl extends ScrollView {
        public AndroidStageTextImpl(Context context) {
            super(context);
        }

        public AndroidStageTextImpl(Context context, AttributeSet attrs) {
            super(context, attrs);
        }

        public AndroidStageTextImpl(Context context, AttributeSet attrs, int defStyle) {
            super(context, attrs, defStyle);
        }

        @Override // android.widget.ScrollView, android.view.View
        protected void onSizeChanged(int w, int h, int oldw, int oldh) {
            super.onSizeChanged(w, h, oldw, oldh);
        }

        @Override // android.widget.ScrollView, android.widget.FrameLayout, android.view.ViewGroup, android.view.View
        protected void onLayout(boolean changed, int left, int top, int right, int bottom) {
            AndroidStageText stageText = AndroidStageText.this;
            super.onLayout(changed, left, top, right, bottom);
            if (stageText.mNotifyLayoutComplete) {
                stageText.mNotifyLayoutComplete = false;
                stageText.dispatchCompleteEvent(stageText.mInternalReference);
            }
        }

        @Override // android.view.View
        protected void onDraw(Canvas canvas) {
            if (AndroidStageText.this.mClipBounds != null) {
                canvas.save();
                int dx = -AndroidStageText.this.mViewBounds.left;
                int dy = -AndroidStageText.this.mViewBounds.top;
                Rect r = new Rect(AndroidStageText.this.mClipBounds.left + dx, AndroidStageText.this.mClipBounds.top + dy, AndroidStageText.this.mClipBounds.right + dx, AndroidStageText.this.mClipBounds.bottom + dy);
                canvas.clipRect(r);
                super.onDraw(canvas);
                canvas.restore();
                return;
            }
            super.onDraw(canvas);
        }
    }

    public class AndroidStageTextEditText extends EditText {
        private int mLastFocusDirection;
        private View m_focusedChildView;
        private boolean m_hasFocus;
        private boolean m_inRequestChildFocus;

        public AndroidStageTextEditText(Context context) {
            super(context);
            this.m_inRequestChildFocus = false;
            this.m_focusedChildView = null;
            this.m_hasFocus = false;
            this.mLastFocusDirection = 0;
            setBackgroundDrawable(null);
            setCompoundDrawablePadding(0);
            setPadding(0, 0, 0, 0);
        }

        public AndroidStageTextEditText(Context context, AttributeSet attrs) {
            super(context, attrs);
            this.m_inRequestChildFocus = false;
            this.m_focusedChildView = null;
            this.m_hasFocus = false;
            this.mLastFocusDirection = 0;
        }

        public AndroidStageTextEditText(Context context, AttributeSet attrs, int defStyle) {
            super(context, attrs, defStyle);
            this.m_inRequestChildFocus = false;
            this.m_focusedChildView = null;
            this.m_hasFocus = false;
            this.mLastFocusDirection = 0;
        }

        @Override // android.widget.TextView, android.view.View
        protected void onDraw(Canvas canvas) {
            if (AndroidStageText.this.mClipBounds != null) {
                canvas.save();
                int dx = -AndroidStageText.this.mViewBounds.left;
                int dy = -AndroidStageText.this.mViewBounds.top;
                Rect r = new Rect(AndroidStageText.this.mClipBounds.left + dx, AndroidStageText.this.mClipBounds.top + dy, AndroidStageText.this.mClipBounds.right + dx, AndroidStageText.this.mClipBounds.bottom + dy);
                canvas.clipRect(r);
                super.onDraw(canvas);
                canvas.restore();
                return;
            }
            super.onDraw(canvas);
        }

        @Override // android.view.View
        public boolean dispatchTouchEvent(MotionEvent event) {
            if (!this.m_hasFocus) {
                requestFocus();
            }
            return super.dispatchTouchEvent(event);
        }

        private class DelayedTransparentRegionUpdate implements Runnable {
            private AIRWindowSurfaceView m_AIRSurface;
            private int m_freqMsecs;
            private int m_nUpdates;
            private AndroidStageTextImpl m_stageText;

            public DelayedTransparentRegionUpdate(int nUpdates, int freqMsecs, AndroidStageTextImpl stageText, AIRWindowSurfaceView surface) {
                this.m_nUpdates = nUpdates;
                this.m_freqMsecs = freqMsecs;
                this.m_stageText = stageText;
                this.m_AIRSurface = surface;
            }

            @Override // java.lang.Runnable
            public void run() {
                if (this.m_stageText != null && this.m_AIRSurface != null) {
                    this.m_stageText.requestTransparentRegion(this.m_AIRSurface);
                }
                int i = this.m_nUpdates - 1;
                this.m_nUpdates = i;
                if (i > 0) {
                    this.m_stageText.postDelayed(this, this.m_freqMsecs);
                }
            }
        }

        @Override // android.widget.TextView, android.view.View
        protected void onLayout(boolean changed, int left, int top, int right, int bottom) {
            AndroidStageText stageText = AndroidStageText.this;
            super.onLayout(changed, left, top, right, bottom);
            if (stageText.mNotifyLayoutComplete) {
                stageText.mNotifyLayoutComplete = false;
                stageText.dispatchCompleteEvent(stageText.mInternalReference);
            }
            AndroidStageText.this.mView.postDelayed(new DelayedTransparentRegionUpdate(10, 75, AndroidStageText.this.mView, AndroidStageText.this.mAIRSurface), 75L);
        }

        private void dispatchFocusEvent(boolean focused, int direction) {
            if (this.m_hasFocus != focused) {
                this.m_hasFocus = focused;
                AndroidStageText stageText = AndroidStageText.this;
                if (stageText.mInternalReference != 0) {
                    if (stageText.mAIRSurface != null) {
                        stageText.mAIRSurface.updateFocusedStageText(stageText, this.m_hasFocus);
                    }
                    if (focused) {
                        stageText.dispatchFocusIn(stageText.mInternalReference, direction);
                    }
                }
            }
        }

        @Override // android.widget.TextView, android.view.View
        protected void onFocusChanged(boolean focused, int direction, Rect previouslyFocusedRect) {
            super.onFocusChanged(focused, direction, previouslyFocusedRect);
            if (direction == 0) {
                direction = this.mLastFocusDirection;
            }
            this.mLastFocusDirection = 0;
            dispatchFocusEvent(focused, direction);
        }

        @Override // android.widget.TextView
        protected void onTextChanged(CharSequence text, int start, int before, int after) {
            super.onTextChanged(text, start, before, after);
            AndroidStageText stageText = AndroidStageText.this;
            if (stageText.mInternalReference != 0) {
                stageText.dispatchChangeEvent(stageText.mInternalReference);
            }
        }

        @Override // android.widget.TextView, android.view.View
        public boolean onTouchEvent(MotionEvent e) {
            int action;
            boolean allUp = true;
            for (int i = 0; i < e.getPointerCount(); i++) {
                int action2 = e.getAction();
                e.getPointerId(i);
                if ((e.getPointerCount() == 1 || e.getPointerId(i) == e.getPointerId((65280 & action2) >> 8)) && (action = action2 & 255) != 6 && action != 1) {
                    allUp = false;
                    break;
                }
            }
            if (allUp) {
                if (Build.VERSION.SDK_INT >= 11 || !AndroidStageText.this.mMenuInvoked) {
                    AndroidStageText.this.invokeSoftKeyboard(AndroidStageText.this.mInternalReference);
                }
                AndroidStageText.this.mMenuInvoked = false;
            }
            boolean result = super.onTouchEvent(e);
            return result;
        }

        @Override // android.widget.TextView, android.view.View
        public void onCreateContextMenu(ContextMenu menu) {
            AndroidStageText.this.mMenuInvoked = true;
            AndroidStageText.this.mSelectionChanged = false;
            super.onCreateContextMenu(menu);
        }

        @Override // android.widget.EditText, android.widget.TextView
        public boolean onTextContextMenuItem(int id) {
            AndroidStageText.this.mInContentMenu = true;
            boolean result = super.onTextContextMenuItem(id);
            AndroidStageText.this.mInContentMenu = false;
            AndroidStageText.this.mMenuInvoked = false;
            return result;
        }

        @Override // android.widget.TextView
        public void onSelectionChanged(int selStart, int selEnd) {
            super.onSelectionChanged(selStart, selEnd);
            AndroidStageText.this.mSelectionChanged = true;
            if (AndroidStageText.this.mAIRSurface != null && AndroidStageText.this.mInContentMenu) {
                AndroidStageText.this.mAIRSurface.showSoftKeyboard(true, AndroidStageText.this.mTextView);
                AndroidStageText.this.invokeSoftKeyboard(AndroidStageText.this.mInternalReference);
            }
        }

        @Override // android.widget.TextView, android.view.View, android.view.KeyEvent.Callback
        public boolean onKeyDown(int keyCode, KeyEvent event) {
            boolean result = false;
            switch (keyCode) {
                case 4:
                case Place.TYPE_MUSEUM /* 66 */:
                case Place.TYPE_SCHOOL /* 82 */:
                    if (!AndroidStageText.this.enterKeyDispatched) {
                        result = AndroidStageText.this.handleKeyEvent(AndroidStageText.this.mInternalReference, event.getAction(), keyCode);
                    }
                    break;
            }
            if (!result) {
                return super.onKeyDown(keyCode, event);
            }
            return result;
        }

        @Override // android.widget.TextView, android.view.View, android.view.KeyEvent.Callback
        public boolean onKeyUp(int keyCode, KeyEvent event) {
            switch (keyCode) {
                case 4:
                case Place.TYPE_MUSEUM /* 66 */:
                case Place.TYPE_SCHOOL /* 82 */:
                    if (!AndroidStageText.this.enterKeyDispatched) {
                        AndroidStageText.this.handleKeyEvent(AndroidStageText.this.mInternalReference, event.getAction(), keyCode);
                    }
                    break;
            }
            boolean result = super.onKeyUp(keyCode, event);
            AndroidStageText.this.enterKeyDispatched = false;
            return result;
        }

        @Override // android.widget.TextView, android.view.View
        public boolean onKeyPreIme(int keyCode, KeyEvent event) {
            if (AndroidStageText.this.mAIRSurface != null && keyCode == 4 && event.getAction() == 0) {
                AndroidStageText.this.mAIRSurface.DispatchSoftKeyboardEventOnBackKey();
            }
            return super.onKeyPreIme(keyCode, event);
        }

        @Override // android.view.View
        public ActionMode startActionMode(ActionMode.Callback callback) {
            if (AndroidStageText.this.mAIRSurface != null && AndroidStageText.this.mSelectionChanged) {
                AndroidStageText.this.mAIRSurface.showSoftKeyboard(true, AndroidStageText.this.mTextView);
                AndroidStageText.this.invokeSoftKeyboard(AndroidStageText.this.mInternalReference);
                AndroidStageText.this.mSelectionChanged = false;
            }
            return super.startActionMode(callback);
        }
    }

    public AndroidStageText(boolean multiline) {
        Typeface customfont;
        this.mDisplayAsPassword = false;
        this.mMultiline = false;
        this.mSavedKeyListener = null;
        this.mMultiline = multiline;
        this.mDisplayAsPassword = false;
        this.mView.setFillViewport(true);
        if (Build.VERSION.SDK_INT >= 11) {
            this.mView.setLayerType(1, null);
        }
        this.mTextView = new AndroidStageTextEditText(this.mContext);
        this.mTextView.setImeOptions(301989888);
        this.mSavedKeyListener = this.mTextView.getKeyListener();
        setFontSize(12);
        setInputType();
        this.mView.addView(this.mTextView, new ViewGroup.LayoutParams(-1, -2));
        if (!multiline) {
            this.mTextView.setSingleLine(true);
        } else {
            this.mTextView.setTransformationMethod(null);
            this.mTextView.setHorizontallyScrolling(false);
        }
        this.mTextView.setGravity(3);
        if (!MapCreate && !AndroidActivityWrapper.GetAndroidActivityWrapper().embeddedFonts()) {
            MapCreate = true;
        }
        if (!MapCreate) {
            MapCreate = true;
            try {
                String[] fileNames = this.mContext.getAssets().list("customEmbeddedFonts");
                new String();
                for (String name : fileNames) {
                    String path = "customEmbeddedFonts/" + name;
                    try {
                        this.mContext.getAssets().open(path);
                        String ext = path.substring(path.lastIndexOf(46) + 1);
                        if ((ext.equals("ttf") || ext.equals("otf")) && (customfont = Typeface.createFromAsset(this.mContext.getAssets(), path)) != null) {
                            String fname = name.substring(0, name.lastIndexOf(46));
                            FontMap.put(fname, customfont);
                        }
                    } catch (IOException e) {
                    }
                }
            } catch (IOException ioe) {
                ioe.printStackTrace();
            }
        }
    }

    @Override // com.adobe.air.AndroidActivityWrapper.StateChangeCallback
    public void onActivityStateChanged(AndroidActivityWrapper.ActivityState state) {
    }

    @Override // com.adobe.air.AndroidActivityWrapper.StateChangeCallback
    public void onConfigurationChanged(Configuration config) {
    }

    public void setInternalReference(long objRef) {
        this.mInternalReference = objRef;
    }

    public void destroyInternals() {
        removeFromStage();
        this.mInternalReference = 0L;
        this.mView = null;
        this.mClipBounds = null;
        this.mTextView = null;
    }

    public void addToStage(AIRWindowSurfaceView view) {
        if (this.mLayout != null) {
            removeFromStage();
        }
        this.mAIRSurface = view;
        AndroidActivityWrapper activityWrapper = view.getActivityWrapper();
        activityWrapper.addActivityStateChangeListner(this);
        this.mLayout = activityWrapper.getOverlaysLayout(true);
        this.mLayout.addView(this.mView, new RelativeLayout.LayoutParams(this.mGlobalBounds.width(), this.mGlobalBounds.height()));
        this.mTextView.setOnEditorActionListener(new TextView.OnEditorActionListener() { // from class: com.adobe.air.AndroidStageText.1
            @Override // android.widget.TextView.OnEditorActionListener
            public boolean onEditorAction(TextView v, int actionId, KeyEvent event) {
                AndroidStageText.this.enterKeyDispatched = true;
                switch (actionId) {
                    case 2:
                    case 3:
                        boolean retDVal = AndroidStageText.this.handleKeyEvent(AndroidStageText.this.mInternalReference, 0, 66);
                        AndroidStageText.this.handleKeyEvent(AndroidStageText.this.mInternalReference, 1, 66);
                        return retDVal;
                    case 4:
                    default:
                        return false;
                    case 5:
                        boolean retDVal2 = AndroidStageText.this.handleKeyEvent(AndroidStageText.this.mInternalReference, 0, 66);
                        AndroidStageText.this.handleKeyEvent(AndroidStageText.this.mInternalReference, 1, 66);
                        return retDVal2;
                    case 6:
                        AndroidStageText.this.handleKeyEvent(AndroidStageText.this.mInternalReference, 0, 66);
                        AndroidStageText.this.handleKeyEvent(AndroidStageText.this.mInternalReference, 1, 66);
                        AndroidStageText.this.mAIRSurface.DispatchSoftKeyboardEventOnBackKey();
                        return false;
                }
            }
        });
    }

    public void removeFromStage() {
        if (this.mLayout != null) {
            this.mLayout.removeView(this.mView);
            this.mLayout = null;
        }
        if (this.mAIRSurface != null) {
            AndroidActivityWrapper activityWrapper = this.mAIRSurface.getActivityWrapper();
            activityWrapper.didRemoveOverlay();
            activityWrapper.removeActivityStateChangeListner(this);
            this.mAIRSurface.updateFocusedStageText(this, false);
        }
        this.mAIRSurface = null;
    }

    public void setVisibility(boolean visible) {
        int newVisibility = visible ? 0 : 4;
        if (this.mView.getVisibility() != newVisibility) {
            this.mView.setVisibility(newVisibility);
            if (visible) {
                this.mTextView.invalidate();
            }
        }
    }

    public long updateViewBoundsWithKeyboard(int windowHeight) {
        int hiddenHeight;
        int panning = 0;
        this.mGlobalBounds = this.mBounds;
        if (this.mAIRSurface != null) {
            Rect visibleBounds = new Rect(0, 0, this.mAIRSurface.getVisibleBoundWidth(), this.mAIRSurface.getVisibleBoundHeight());
            if (!visibleBounds.contains(this.mBounds)) {
                int top = Math.min(Math.max(0, this.mBounds.top), windowHeight);
                int bottom = Math.min(Math.max(0, this.mBounds.bottom), windowHeight);
                if (top == bottom || (hiddenHeight = bottom - visibleBounds.bottom) <= 0) {
                    return 0L;
                }
                if (hiddenHeight <= top) {
                    panning = hiddenHeight;
                } else {
                    panning = top;
                    this.mGlobalBounds = new Rect(this.mBounds);
                    this.mGlobalBounds.bottom = visibleBounds.bottom + panning;
                }
            }
        }
        refreshGlobalBounds(false);
        return panning;
    }

    public void resetGlobalBounds() {
        this.mGlobalBounds = this.mBounds;
        refreshGlobalBounds(false);
    }

    private void refreshGlobalBounds(final boolean doCompleteDispatch) {
        if (this.mView != null) {
            this.mView.post(new Runnable() { // from class: com.adobe.air.AndroidStageText.2
                @Override // java.lang.Runnable
                public void run() {
                    if (AndroidStageText.this.mView != null) {
                        RelativeLayout.LayoutParams params = new RelativeLayout.LayoutParams(AndroidStageText.this.mGlobalBounds.width(), AndroidStageText.this.mGlobalBounds.height());
                        params.leftMargin = AndroidStageText.this.mGlobalBounds.left;
                        params.topMargin = AndroidStageText.this.mGlobalBounds.top;
                        AndroidStageText.this.mView.setLayoutParams(params);
                        AndroidStageText.this.mView.requestLayout();
                        if (doCompleteDispatch) {
                            AndroidStageText.this.mNotifyLayoutComplete = true;
                        }
                    }
                }
            });
        }
    }

    public void adjustViewBounds(double x, double y, double width, double height, double scaleFactor) {
        this.mViewBounds = new Rect((int) x, (int) y, (int) (x + width), (int) (y + height));
        if (scaleFactor != this.mScaleFactor) {
            this.mScaleFactor = scaleFactor;
            setFontSize(this.mFontSize);
        }
        this.mBounds = this.mViewBounds;
        if (this.mClip != null) {
            this.mBounds.intersect(this.mClipBounds);
        }
        this.mGlobalBounds = this.mBounds;
        refreshGlobalBounds(true);
    }

    public void setClipBounds(double x, double y, double width, double height) {
        this.mClipBounds = new Rect((int) x, (int) y, (int) (x + width), (int) (y + height));
        this.mBounds = this.mViewBounds;
        this.mTextView.invalidate();
        refreshGlobalBounds(true);
    }

    public void removeClip() {
        AIRWindowSurfaceView aIRWindowSurfaceView = this.mAIRSurface;
        this.mBounds = this.mViewBounds;
        this.mClipBounds = null;
        this.mTextView.invalidate();
        refreshGlobalBounds(true);
    }

    public void setText(String text) {
        InputFilter[] filters = this.mTextView.getFilters();
        this.mTextView.setFilters(new InputFilter[0]);
        this.mTextView.setText(text, (!this.mEditable || this.mDisableInteraction) ? TextView.BufferType.NORMAL : TextView.BufferType.EDITABLE);
        this.mTextView.setFilters(filters);
    }

    public String getText() {
        String text = this.mTextView.getText().toString();
        return text;
    }

    public void setKeyboardType(int type) {
        this.mKeyboardType = type;
        setInputType();
    }

    public int getKeyboardType() {
        return this.mKeyboardType;
    }

    public void setDisplayAsPassword(boolean password) {
        this.mDisplayAsPassword = password;
        if (password) {
            this.mTextView.setTransformationMethod(PasswordTransformationMethod.getInstance());
        } else if (!this.mMultiline) {
            this.mTextView.setTransformationMethod(SingleLineTransformationMethod.getInstance());
        } else {
            this.mTextView.setTransformationMethod(null);
        }
        setInputType();
    }

    private void setInputType() {
        int inputType = 1;
        if (this.mDisplayAsPassword) {
            if (this.mKeyboardType == 3) {
                inputType = 18;
            } else {
                inputType = 129;
            }
        } else {
            switch (this.mKeyboardType) {
                case 1:
                case 4:
                    inputType = 1;
                    break;
                case 2:
                    inputType = 17;
                    break;
                case 3:
                    inputType = 2;
                    break;
                case 5:
                    inputType = 33;
                    break;
                case 6:
                    inputType = 3;
                    break;
                case 7:
                    inputType = 8194;
                    break;
            }
        }
        if ((inputType & 15) == 1) {
            if (this.mAutoCorrect) {
                inputType |= 32768;
            } else {
                inputType |= 524288;
            }
            if (this.mAutoCapitalize != 0) {
                switch (this.mAutoCapitalize) {
                    case 1:
                        inputType |= 8192;
                        break;
                    case 2:
                        inputType |= 16384;
                        break;
                    case 3:
                        inputType |= 4096;
                        break;
                }
            }
        }
        if (this.mMultiline) {
            inputType |= 131072;
        }
        this.mTextView.setRawInputType(inputType);
        this.mTextView.invalidate();
    }

    public void setEditable(boolean inIsEditable) {
        if (inIsEditable != this.mEditable) {
            this.mEditable = inIsEditable;
            if (!this.mDisableInteraction) {
                InputFilter[] filters = this.mTextView.getFilters();
                this.mTextView.setFilters(new InputFilter[0]);
                this.mTextView.setText(this.mTextView.getText(), this.mEditable ? TextView.BufferType.EDITABLE : TextView.BufferType.NORMAL);
                this.mTextView.setFilters(filters);
                this.mTextView.setKeyListener(this.mEditable ? this.mSavedKeyListener : null);
                if (this.mEditable) {
                    setInputType();
                }
            }
        }
    }

    public void setDisableInteraction(boolean var) {
        this.mDisableInteraction = var;
        InputFilter[] filters = this.mTextView.getFilters();
        this.mTextView.setFilters(new InputFilter[0]);
        if (var) {
            this.mTextView.setText(this.mTextView.getText(), TextView.BufferType.NORMAL);
            this.mTextView.setFilters(filters);
            this.mTextView.setKeyListener(null);
        } else {
            this.mTextView.setText(this.mTextView.getText(), this.mEditable ? TextView.BufferType.EDITABLE : TextView.BufferType.NORMAL);
            this.mTextView.setFilters(filters);
            this.mTextView.setKeyListener(this.mEditable ? this.mSavedKeyListener : null);
            if (this.mEditable) {
                setInputType();
            }
        }
    }

    public void setTextColor(int red, int green, int blue, int alpha) {
        this.mTextColor = Color.argb(alpha, red, green, blue);
        this.mTextView.setTextColor(this.mTextColor);
        this.mTextView.invalidate();
    }

    public int getTextColor() {
        return this.mTextColor;
    }

    private RectShape getShapeForBounds(Rect bounds) {
        RectShape rs = new RectShape();
        rs.resize(bounds.width(), bounds.height());
        return rs;
    }

    public void setBackgroundColor(int red, int green, int blue, int alpha) {
        this.mBBDrawable.setBkgColor(Color.argb(alpha, red, green, blue));
        this.mTextView.invalidate();
    }

    public int getBackgroundColor() {
        return this.mBBDrawable.mBkgColor;
    }

    public void setBackground(boolean inBackground) {
        if (this.mBBDrawable.mHaveBkg != inBackground) {
            this.mBBDrawable.mHaveBkg = inBackground;
            this.mTextView.invalidate();
        }
    }

    public void setBorderColor(int red, int green, int blue, int alpha) {
        this.mBBDrawable.setBorderColor(Color.argb(alpha, red, green, blue));
        this.mTextView.invalidate();
    }

    public int getBorderColor() {
        return this.mBBDrawable.mBorderColor;
    }

    public void setBorder(boolean inBorder) {
        if (this.mBBDrawable.mHaveBorder != inBorder) {
            this.mBBDrawable.mHaveBorder = inBorder;
            this.mTextView.invalidate();
        }
    }

    public void setAutoCapitalize(int inAutoCapitalize) {
        if (this.mAutoCapitalize != inAutoCapitalize) {
            this.mAutoCapitalize = inAutoCapitalize;
            setInputType();
        }
    }

    public int getAutoCapitalize() {
        return this.mAutoCapitalize;
    }

    public void setAutoCorrect(boolean inIsAutoCorrect) {
        if (this.mAutoCorrect != inIsAutoCorrect) {
            this.mAutoCorrect = inIsAutoCorrect;
            setInputType();
        }
    }

    public int getReturnKeyLabel() {
        return this.mReturnKeyLabel;
    }

    public void setReturnKeyLabel(int type) {
        int imeOption = 0;
        this.mReturnKeyLabel = type;
        switch (type) {
            case 0:
                imeOption = 0;
                break;
            case 1:
                imeOption = 6;
                break;
            case 2:
                imeOption = 2;
                break;
            case 3:
                imeOption = 5;
                break;
            case 4:
                imeOption = 3;
                break;
        }
        this.mTextView.setImeOptions(imeOption | 301989888);
    }

    private class RestrictFilter implements InputFilter {
        private static final int kMapSize = 8192;
        private String mPattern;
        private byte[] m_map;

        public RestrictFilter(String pattern) {
            this.mPattern = null;
            this.m_map = null;
            this.mPattern = pattern;
            if (pattern != null && !"".equals(pattern)) {
                this.m_map = new byte[8192];
                SetAll(false);
                boolean inBackSlash = false;
                boolean inRange = false;
                boolean setFlag = true;
                char lastCode = 0;
                if (pattern.charAt(0) == '^') {
                    SetAll(true);
                }
                for (int i = 0; i < pattern.length(); i++) {
                    char code = pattern.charAt(i);
                    boolean acceptCode = false;
                    if (!inBackSlash) {
                        switch (code) {
                            case '-':
                                inRange = true;
                                break;
                            case Place.TYPE_TRAIN_STATION /* 92 */:
                                inBackSlash = true;
                                break;
                            case Place.TYPE_UNIVERSITY /* 94 */:
                                setFlag = !setFlag;
                                break;
                            default:
                                acceptCode = true;
                                break;
                        }
                    } else {
                        acceptCode = true;
                        inBackSlash = false;
                    }
                    if (acceptCode) {
                        if (inRange) {
                            for (char j = lastCode; j <= code; j = (char) (j + 1)) {
                                SetCode(j, setFlag);
                            }
                            inRange = false;
                            lastCode = 0;
                        } else {
                            SetCode(code, setFlag);
                            lastCode = code;
                        }
                    }
                }
            }
        }

        @Override // android.text.InputFilter
        public CharSequence filter(CharSequence source, int start, int end, Spanned dest, int dstart, int dend) {
            CharSequence result;
            if (this.mPattern == null) {
                result = null;
            } else if (this.m_map == null) {
                result = "";
            } else {
                boolean keepOriginal = true;
                StringBuffer sb = new StringBuffer(end - start);
                int start_index = start;
                if (end - start > 1) {
                    int index = 0;
                    while (start + index < end && dstart + index < dend && source.charAt(start + index) == dest.charAt(dstart + index)) {
                        sb.append(source.charAt(start + index));
                        index++;
                    }
                    start_index = start + index;
                }
                for (int i = start_index; i < end; i++) {
                    char code = source.charAt(i);
                    if (!IsCharAvailable(code)) {
                        keepOriginal = false;
                    } else {
                        sb.append(code);
                    }
                }
                if (keepOriginal) {
                    return null;
                }
                if (!(source instanceof Spanned)) {
                    return sb;
                }
                SpannableString sp = new SpannableString(sb);
                TextUtils.copySpansFrom((Spanned) source, start, sb.length(), null, sp, 0);
                return sp;
            }
            return result;
        }

        boolean IsEmpty() {
            return this.mPattern != null;
        }

        boolean IsCharAvailable(char code) {
            if (this.mPattern == null) {
            }
            return (this.m_map == null || (this.m_map[code >> 3] & (1 << (code & 7))) == 0) ? false : true;
        }

        void SetCode(char code, boolean on) {
            if (on) {
                byte[] bArr = this.m_map;
                int i = code >> 3;
                bArr[i] = (byte) (bArr[i] | (1 << (code & 7)));
            } else {
                byte[] bArr2 = this.m_map;
                int i2 = code >> 3;
                bArr2[i2] = (byte) (bArr2[i2] & ((1 << (code & 7)) ^ (-1)));
            }
        }

        void SetAll(boolean on) {
            byte val = (byte) (on ? 255 : 0);
            for (int i = 0; i < 8192; i++) {
                this.m_map[i] = val;
            }
        }
    }

    private void applyFilters() {
        int nFilters = this.mMaxChars != 0 ? 0 + 1 : 0;
        if (this.mRestrict != null) {
            nFilters++;
        }
        InputFilter[] filters = new InputFilter[nFilters];
        int i = 0;
        if (this.mMaxChars != 0) {
            filters[0] = new InputFilter.LengthFilter(this.mMaxChars);
            i = 0 + 1;
        }
        if (this.mRestrict != null) {
            filters[i] = new RestrictFilter(this.mRestrict);
            int i2 = i + 1;
        }
        this.mTextView.setFilters(filters);
    }

    public String getRestrict() {
        return this.mRestrict;
    }

    public void clearRestrict() {
        this.mRestrict = null;
        applyFilters();
    }

    public void setRestrict(String inRestrict) {
        this.mRestrict = inRestrict;
        applyFilters();
    }

    public int getMaxChars() {
        return this.mMaxChars;
    }

    public void setMaxChars(int maxChars) {
        if (maxChars != this.mMaxChars) {
            this.mMaxChars = maxChars;
            applyFilters();
        }
    }

    public String getLocale() {
        return this.mLocale;
    }

    public void setLocale(String inLocale) {
        this.mLocale = inLocale;
    }

    public boolean getPreventDefault() {
        return this.mPreventDefault;
    }

    public void setPreventDefault(boolean inValue) {
        this.mPreventDefault = inValue;
    }

    public int getAlign() {
        return this.mAlign;
    }

    public void setAlign(int alignment) {
        this.mAlign = alignment;
        switch (alignment) {
            case 0:
            case 4:
                this.mTextView.setGravity(3);
                break;
            case 1:
            case 5:
                this.mTextView.setGravity(5);
                break;
            case 2:
                this.mTextView.setGravity(1);
                break;
        }
        this.mTextView.invalidate();
    }

    public void setFontSize(int size) {
        this.mFontSize = size;
        this.mTextView.setTextSize(0, (int) ((((double) size) * this.mScaleFactor) + 0.5d));
        this.mTextView.invalidate();
    }

    public int getFontSize() {
        return this.mFontSize;
    }

    public void setBold(boolean bold) {
        this.mBold = bold;
        updateTypeface();
    }

    public void setItalic(boolean italic) {
        this.mItalic = italic;
        updateTypeface();
    }

    public void setFontFamily(String font) {
        this.mFont = font;
        updateTypeface();
    }

    public void updateTypeface() {
        int style = this.mBold ? 0 | 1 : 0;
        if (this.mItalic) {
            style |= 2;
        }
        Typeface customFontFromMap = FontMap.get(this.mFont);
        if (customFontFromMap != null) {
            this.mTextView.setTypeface(customFontFromMap);
        } else {
            Typeface tf = Typeface.create(this.mFont, style);
            if (tf != null) {
                this.mTextView.setTypeface(tf, style);
            } else {
                switch (style) {
                    case 0:
                        this.mTextView.setTypeface(Typeface.DEFAULT);
                        break;
                    case 1:
                        this.mTextView.setTypeface(Typeface.DEFAULT_BOLD);
                        break;
                }
            }
        }
        this.mTextView.invalidate();
    }

    public void assignFocus() {
        this.mTextView.requestFocus();
        if (!this.mPreventDefault) {
            this.mAIRSurface.showSoftKeyboard(true, this.mTextView);
        }
        invokeSoftKeyboard(this.mInternalReference);
    }

    public void clearFocus() {
        if (this.mTextView.hasFocus()) {
            this.mTextView.clearFocus();
            this.mAIRSurface.requestFocus();
        }
        if (this.mMenuInvoked && this.mDisableInteraction) {
            this.mAIRSurface.showSoftKeyboard(false, this.mTextView);
        }
    }

    public void selectRange(int anchorIndex, int activeIndex) {
        int length = this.mTextView.length();
        if (anchorIndex < 0) {
            anchorIndex = 0;
        } else if (anchorIndex > length) {
            anchorIndex = length;
        }
        if (activeIndex < 0) {
            activeIndex = 0;
        } else if (activeIndex > length) {
            activeIndex = length;
        }
        this.mTextView.setSelection(anchorIndex, activeIndex);
        this.mTextView.invalidate();
    }

    public int getSelectionAnchorIndex() {
        return this.mTextView.getSelectionStart();
    }

    public int getSelectionActiveIndex() {
        return this.mTextView.getSelectionEnd();
    }

    public Bitmap captureSnapshot(int width, int height) {
        Bitmap bitmap = null;
        if (width >= 0 && height >= 0 && (width != 0 || height != 0)) {
            Bitmap.Config config = Bitmap.Config.ARGB_8888;
            bitmap = Bitmap.createBitmap(width, height, config);
            Canvas canvas = new Canvas(bitmap);
            canvas.translate(-this.mView.getScrollX(), -this.mView.getScrollY());
            if (this.mScaleFactor != 0.0d) {
                canvas.scale((float) (1.0d / this.mScaleFactor), (float) (1.0d / this.mScaleFactor));
            }
            boolean isHorizontalScrollBarEnabled = this.mView.isHorizontalScrollBarEnabled();
            boolean isVerticalScrollBarEnabled = this.mView.isVerticalScrollBarEnabled();
            this.mView.setHorizontalScrollBarEnabled(false);
            this.mView.setVerticalScrollBarEnabled(false);
            try {
                this.mView.draw(canvas);
            } catch (Exception e) {
                bitmap = null;
            }
            this.mView.setHorizontalScrollBarEnabled(isHorizontalScrollBarEnabled);
            this.mView.setVerticalScrollBarEnabled(isVerticalScrollBarEnabled);
        }
        return bitmap;
    }
}
