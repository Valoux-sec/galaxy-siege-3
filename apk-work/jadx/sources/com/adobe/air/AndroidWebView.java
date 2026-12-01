package com.adobe.air;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.res.Configuration;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Picture;
import android.graphics.Rect;
import android.net.Uri;
import android.net.http.SslError;
import android.os.Build;
import android.support.v4.media.TransportMediator;
import android.support.v4.view.ViewCompat;
import android.util.AttributeSet;
import android.util.Base64;
import android.util.Log;
import android.view.KeyEvent;
import android.view.MotionEvent;
import android.view.View;
import android.view.ViewGroup;
import android.webkit.SslErrorHandler;
import android.webkit.URLUtil;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.AutoCompleteTextView;
import android.widget.FrameLayout;
import android.widget.RelativeLayout;
import com.adobe.air.wand.view.CompanionView;
import java.io.UnsupportedEncodingException;
import java.lang.reflect.Method;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AndroidWebView implements AndroidActivityWrapper.StateChangeCallback {
    private static final int ERROR_OTHER = 0;
    private static final int ERROR_PROTOCOL_UNSUPPORTED = 3229;
    private static final int FOCUS_DOWN = 3;
    private static final int FOCUS_NONE = 1;
    private static final int FOCUS_UP = 2;
    private static final String LOG_TAG = "AndroidWebView";
    private AIRWindowSurfaceView mAIRSurface;
    private WebViewCustomView mCustomViewHolder;
    private RelativeLayout mLayout;
    private Rect mBounds = null;
    private Rect mGlobalBounds = null;
    private String mUrl = null;
    private long mInternalReference = 0;
    private Context mContext = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity();
    private AndroidWebViewImpl mView = new AndroidWebViewImpl(this.mContext);

    /* JADX INFO: Access modifiers changed from: private */
    public native void dispatchFocusIn(long j, int i);

    /* JADX INFO: Access modifiers changed from: private */
    public native void dispatchFocusOut(long j, int i);

    private native void dispatchLoadComplete(long j);

    private native void dispatchLoadError(long j, String str, int i);

    private native boolean dispatchLocationChange(long j);

    private native boolean dispatchLocationChanging(long j, String str);

    public class WebViewCustomView {
        private WebChromeClient.CustomViewCallback mCallback;
        private FrameLayout mCustomViewHolder;

        public WebViewCustomView() {
        }

        public void onShowCustomView(View view, WebChromeClient.CustomViewCallback callback) {
            if (this.mCallback != null) {
                callback.onCustomViewHidden();
                return;
            }
            this.mCallback = callback;
            View mainView = AndroidActivityWrapper.GetAndroidActivityWrapper().getView();
            mainView.setVisibility(8);
            View overlaysView = AndroidActivityWrapper.GetAndroidActivityWrapper().getOverlaysLayout(false);
            if (overlaysView != null) {
                overlaysView.setVisibility(8);
            }
            this.mCustomViewHolder = new FrameLayout(AndroidWebView.this.mContext) { // from class: com.adobe.air.AndroidWebView.WebViewCustomView.1
                @Override // android.view.ViewGroup, android.view.View
                public boolean dispatchKeyEvent(KeyEvent event) {
                    if (super.dispatchKeyEvent(event)) {
                        return true;
                    }
                    if (event.getAction() == 0 && event.getKeyCode() == 4) {
                        WebViewCustomView.this.onHideCustomView();
                        return true;
                    }
                    return false;
                }
            };
            this.mCustomViewHolder.setBackgroundColor(ViewCompat.MEASURED_STATE_MASK);
            FrameLayout.LayoutParams layoutParams = new FrameLayout.LayoutParams(-1, -1);
            ((ViewGroup) mainView.getParent()).addView(this.mCustomViewHolder, layoutParams);
            FrameLayout.LayoutParams customViewParams = new FrameLayout.LayoutParams(-1, -1, 17);
            this.mCustomViewHolder.addView(view, customViewParams);
            this.mCustomViewHolder.bringToFront();
            this.mCustomViewHolder.requestFocus();
        }

        public void onHideCustomView() {
            if (this.mCallback != null && this.mCustomViewHolder != null) {
                View mainView = AndroidActivityWrapper.GetAndroidActivityWrapper().getView();
                mainView.setVisibility(0);
                View overlaysView = AndroidActivityWrapper.GetAndroidActivityWrapper().getOverlaysLayout(false);
                if (overlaysView != null) {
                    overlaysView.setVisibility(0);
                }
                ((ViewGroup) this.mCustomViewHolder.getParent()).removeView(this.mCustomViewHolder);
                this.mCustomViewHolder = null;
                this.mCallback.onCustomViewHidden();
                this.mCallback = null;
            }
        }
    }

    public class AndroidWebViewImpl extends WebView {
        private int mLastFocusDirection;
        private View m_focusedChildView;
        private boolean m_hasFocus;
        private boolean m_inRequestChildFocus;

        public AndroidWebViewImpl(Context context) {
            super(context);
            this.m_inRequestChildFocus = false;
            this.m_focusedChildView = null;
            this.m_hasFocus = false;
            this.mLastFocusDirection = 0;
        }

        public AndroidWebViewImpl(Context context, AttributeSet attrs) {
            super(context, attrs);
            this.m_inRequestChildFocus = false;
            this.m_focusedChildView = null;
            this.m_hasFocus = false;
            this.mLastFocusDirection = 0;
        }

        public AndroidWebViewImpl(Context context, AttributeSet attrs, int defStyle) {
            super(context, attrs, defStyle);
            this.m_inRequestChildFocus = false;
            this.m_focusedChildView = null;
            this.m_hasFocus = false;
            this.mLastFocusDirection = 0;
        }

        @Override // android.view.ViewGroup, android.view.View
        public boolean dispatchTouchEvent(MotionEvent event) {
            if (!this.m_hasFocus) {
                requestFocus();
            }
            return super.dispatchTouchEvent(event);
        }

        @Override // android.view.ViewGroup, android.view.ViewParent
        public void requestChildFocus(View child, View focused) {
            this.m_inRequestChildFocus = true;
            if (!this.m_hasFocus) {
                setRealFocus(true);
            }
            try {
                this.m_focusedChildView = child;
                super.requestChildFocus(child, focused);
            } finally {
                this.m_inRequestChildFocus = false;
            }
        }

        @Override // android.view.ViewGroup, android.view.ViewParent
        public void clearChildFocus(View child) {
            this.m_inRequestChildFocus = true;
            try {
                super.clearChildFocus(child);
            } finally {
                this.m_inRequestChildFocus = false;
            }
        }

        @Override // android.view.ViewGroup, android.view.View
        public void clearFocus() {
            if (this.m_focusedChildView != null) {
                this.m_focusedChildView.clearFocus();
                if (AutoCompleteTextView.class.isInstance(this.m_focusedChildView)) {
                    AndroidWebView.this.mView.removeView(this.m_focusedChildView);
                }
                this.m_focusedChildView = null;
                setRealFocus(false);
                return;
            }
            super.clearFocus();
        }

        private void setRealFocus(boolean focused) {
            super.onFocusChanged(focused, 0, new Rect());
            invalidate();
            dispatchFocusEvent(focused, 0);
        }

        public boolean isInTextEditingMode() {
            return this.m_hasFocus && !(this.m_focusedChildView == null && getChildCount() == 0);
        }

        private void dispatchFocusEvent(boolean focused, int direction) {
            if (this.m_hasFocus != focused) {
                this.m_hasFocus = focused;
                AndroidWebView webView = AndroidWebView.this;
                if (webView.mInternalReference != 0) {
                    if (AndroidWebView.this.mAIRSurface != null) {
                        AndroidWebView.this.mAIRSurface.updateFocusedStageWebView(webView, this.m_hasFocus);
                    }
                    int flashDirection = 1;
                    if ((direction & 2) == 2) {
                        flashDirection = 3;
                    } else if ((direction & 1) == 1) {
                        flashDirection = 2;
                    }
                    if (focused) {
                        webView.dispatchFocusIn(AndroidWebView.this.mInternalReference, flashDirection);
                    } else {
                        webView.dispatchFocusOut(AndroidWebView.this.mInternalReference, flashDirection);
                    }
                }
            }
        }

        @Override // android.webkit.WebView, android.view.View
        protected void onFocusChanged(boolean focused, int direction, Rect previouslyFocusedRect) {
            super.onFocusChanged(focused, direction, previouslyFocusedRect);
            if (!this.m_inRequestChildFocus || this.m_focusedChildView == null || !this.m_hasFocus) {
                if (direction == 0) {
                    direction = this.mLastFocusDirection;
                }
                this.mLastFocusDirection = 0;
                dispatchFocusEvent(focused, direction);
            }
        }

        @Override // android.webkit.WebView, android.view.ViewGroup, android.view.View
        public boolean dispatchKeyEvent(KeyEvent event) {
            boolean handled = super.dispatchKeyEvent(event);
            if (!handled && event.getAction() == 0) {
                int direction = 0;
                if (event.getKeyCode() == 19) {
                    direction = 33;
                } else if (event.getKeyCode() == 20) {
                    direction = TransportMediator.KEYCODE_MEDIA_RECORD;
                }
                if (direction != 0) {
                    AndroidWebView webView = AndroidWebView.this;
                    this.mLastFocusDirection = direction;
                    webView.setStageFocus(direction);
                    return true;
                }
            }
            if (!handled) {
                handled = AndroidWebView.this.mAIRSurface.dispatchKeyEvent(event);
            }
            return handled;
        }
    }

    public AndroidWebView() {
        WebSettings settings = this.mView.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setBuiltInZoomControls(true);
        settings.setNeedInitialFocus(true);
        boolean debuggingEnabled = AndroidActivityWrapper.GetAndroidActivityWrapper().getWebContentsDebuggingEnabled();
        if (debuggingEnabled && Build.VERSION.SDK_INT >= 19) {
            AndroidWebViewImpl androidWebViewImpl = this.mView;
            AndroidWebViewImpl.setWebContentsDebuggingEnabled(debuggingEnabled);
        }
        if (Build.VERSION.SDK_INT < 18) {
            settings.setPluginState(WebSettings.PluginState.ON);
        }
        if (Build.VERSION.SDK_INT > 15) {
            settings.setAllowUniversalAccessFromFileURLs(true);
        }
        this.mView.setScrollbarFadingEnabled(true);
        this.mView.setScrollBarStyle(CompanionView.kTouchMetaStateIsPen);
        this.mView.setWebChromeClient(new WebChromeClient() { // from class: com.adobe.air.AndroidWebView.1
            private ValueCallback<Uri> mUploadMessage;

            @Override // android.webkit.WebChromeClient
            public void onShowCustomView(View view, WebChromeClient.CustomViewCallback callback) {
                if (AndroidWebView.this.mCustomViewHolder == null) {
                    AndroidWebView.this.mCustomViewHolder = AndroidWebView.this.new WebViewCustomView();
                }
                AndroidWebView.this.mCustomViewHolder.onShowCustomView(view, callback);
            }

            @Override // android.webkit.WebChromeClient
            public void onHideCustomView() {
                if (AndroidWebView.this.mCustomViewHolder != null) {
                    AndroidWebView.this.mCustomViewHolder.onHideCustomView();
                }
            }

            public void openFileChooser(ValueCallback<Uri> uploadFile) {
                if (this.mUploadMessage == null) {
                    this.mUploadMessage = uploadFile;
                    final AndroidActivityWrapper wrapper = AndroidActivityWrapper.GetAndroidActivityWrapper();
                    AndroidActivityWrapper.ActivityResultCallback callback = new AndroidActivityWrapper.ActivityResultCallback() { // from class: com.adobe.air.AndroidWebView.1.1
                        @Override // com.adobe.air.AndroidActivityWrapper.ActivityResultCallback
                        public void onActivityResult(int requestCode, int resultCode, Intent intent) {
                            if (requestCode == 5) {
                                if (AnonymousClass1.this.mUploadMessage != null) {
                                    Uri result = (intent == null || resultCode != -1) ? null : intent.getData();
                                    AnonymousClass1.this.mUploadMessage.onReceiveValue(result);
                                    AnonymousClass1.this.mUploadMessage = null;
                                }
                                wrapper.removeActivityResultListener(this);
                            }
                        }
                    };
                    wrapper.addActivityResultListener(callback);
                    Intent i = new Intent("android.intent.action.GET_CONTENT");
                    i.addCategory("android.intent.category.OPENABLE");
                    i.setType("*/*");
                    Activity activity = wrapper.getActivity();
                    activity.startActivityForResult(Intent.createChooser(i, ""), 5);
                }
            }
        });
        this.mView.setWebViewClient(new WebViewClient() { // from class: com.adobe.air.AndroidWebView.2
            private String mUrl = null;
            private String mLastPageStartedUrl = null;
            private boolean mNoCompleteForUrl = false;

            @Override // android.webkit.WebViewClient
            public void onPageStarted(WebView view, String url, Bitmap favicon) {
                super.onPageStarted(view, url, favicon);
                this.mUrl = url;
                this.mLastPageStartedUrl = url;
            }

            @Override // android.webkit.WebViewClient
            public boolean shouldOverrideUrlLoading(WebView view, String overrideUrl) {
                boolean eventPrevented = this.onLocationChanging(overrideUrl);
                this.mNoCompleteForUrl = eventPrevented;
                return eventPrevented;
            }

            @Override // android.webkit.WebViewClient
            public void onPageFinished(WebView view, String url) {
                if (url != null && this.mNoCompleteForUrl) {
                    this.mNoCompleteForUrl = false;
                    return;
                }
                this.mUrl = url;
                this.mNoCompleteForUrl = false;
                this.onLoadComplete(url);
            }

            @Override // android.webkit.WebViewClient
            public void onReceivedSslError(WebView view, final SslErrorHandler handler, final SslError error) {
                if (this.mUrl != null && error.getCertificate() != null) {
                    final String url = this.mUrl;
                    Thread thread = new Thread() { // from class: com.adobe.air.AndroidWebView.2.1
                        @Override // java.lang.Thread, java.lang.Runnable
                        public void run() {
                            boolean proceed = false;
                            if (error.getCertificate() != null) {
                                SSLSecurityDialog securityDialog = new SSLSecurityDialog();
                                securityDialog.show(url, error.getCertificate());
                                String action = securityDialog.getUserAction();
                                if (action.equals("session")) {
                                    proceed = true;
                                }
                            }
                            if (proceed) {
                                handler.proceed();
                            } else {
                                handler.cancel();
                            }
                        }
                    };
                    thread.start();
                }
            }

            @Override // android.webkit.WebViewClient
            public void doUpdateVisitedHistory(WebView view, String url, boolean isReload) {
                if (this.mLastPageStartedUrl != null && this.mLastPageStartedUrl.equals(url)) {
                    this.onLocationChange(url);
                }
            }

            @Override // android.webkit.WebViewClient
            public void onReceivedError(WebView view, int errorCode, String description, String failingUrl) {
                this.mNoCompleteForUrl = true;
                if (errorCode == -10) {
                    this.onLoadError(failingUrl, "[" + errorCode + "] " + description + ": " + failingUrl, AndroidWebView.ERROR_PROTOCOL_UNSUPPORTED);
                } else {
                    this.onLoadError(failingUrl, "[" + errorCode + "] " + description + ": " + failingUrl, 0);
                }
            }
        });
    }

    public void enableLocalDomStorage() {
        this.mView.getSettings().setDomStorageEnabled(true);
    }

    @Override // com.adobe.air.AndroidActivityWrapper.StateChangeCallback
    public void onActivityStateChanged(AndroidActivityWrapper.ActivityState state) {
        try {
            Method isPausedMethod = WebView.class.getMethod("isPaused", new Class[0]);
            Method onResumeMethod = WebView.class.getMethod("onResume", new Class[0]);
            Method onPauseMethod = WebView.class.getMethod("onPause", new Class[0]);
            boolean isPaused = ((Boolean) isPausedMethod.invoke(this.mView, new Object[0])).booleanValue();
            switch (state) {
                case RESUMED:
                    if (isPaused) {
                        onResumeMethod.invoke(this.mView, new Object[0]);
                        this.mView.resumeTimers();
                    }
                    break;
                case PAUSED:
                    if (!isPaused) {
                        this.mView.pauseTimers();
                        onPauseMethod.invoke(this.mView, new Object[0]);
                    }
                    break;
            }
        } catch (Exception e) {
        }
        switch (state) {
            case STARTED:
                if (this.mCustomViewHolder == null) {
                    this.mCustomViewHolder = new WebViewCustomView();
                }
                break;
            case DESTROYED:
                if (this.mCustomViewHolder != null) {
                    this.mCustomViewHolder.onHideCustomView();
                    this.mCustomViewHolder = null;
                }
                break;
        }
    }

    @Override // com.adobe.air.AndroidActivityWrapper.StateChangeCallback
    public void onConfigurationChanged(Configuration config) {
    }

    public void setInternalReference(long objRef) {
        this.mInternalReference = objRef;
    }

    public void destroyInternals() {
        removedFromStage();
        this.mInternalReference = 0L;
        this.mView.destroy();
        this.mView = null;
    }

    public void stop() {
        this.mView.stopLoading();
    }

    public void reload() {
        this.mView.reload();
    }

    public void setMediaPlaybackRequiresUserAction(boolean val) {
        Log.d(LOG_TAG, "Java - setting val = " + val);
        WebSettings settings = this.mView.getSettings();
        settings.setMediaPlaybackRequiresUserGesture(val);
    }

    public boolean getMediaPlaybackRequiresUserAction() {
        WebSettings settings = this.mView.getSettings();
        return settings.getMediaPlaybackRequiresUserGesture();
    }

    public void goBack() {
        this.mView.goBack();
    }

    public void goForward() {
        this.mView.goForward();
    }

    public boolean canGoBack() {
        return this.mView.canGoBack();
    }

    public boolean canGoForward() {
        return this.mView.canGoForward();
    }

    public void addedToStage(AIRWindowSurfaceView view) {
        if (this.mLayout != null) {
            removedFromStage();
        }
        this.mAIRSurface = view;
        AndroidActivityWrapper activityWrapper = view.getActivityWrapper();
        activityWrapper.addActivityStateChangeListner(this);
        this.mLayout = activityWrapper.getOverlaysLayout(true);
        this.mLayout.addView(this.mView, new RelativeLayout.LayoutParams(0, 0));
    }

    public void removedFromStage() {
        if (this.mLayout != null) {
            this.mLayout.removeView(this.mView);
            this.mLayout = null;
            AndroidActivityWrapper activityWrapper = this.mAIRSurface.getActivityWrapper();
            activityWrapper.didRemoveOverlay();
            activityWrapper.removeActivityStateChangeListner(this);
            this.mAIRSurface.updateFocusedStageWebView(this, false);
        }
        this.mAIRSurface = null;
    }

    public void setVisibility(boolean visible) {
        int newVisibility = visible ? 0 : 4;
        if (this.mView.getVisibility() != newVisibility) {
            this.mView.setVisibility(newVisibility);
        }
    }

    public long updateViewBoundsWithKeyboard(int windowHeight) {
        int hiddenHeight;
        int panning = 0;
        this.mGlobalBounds = this.mBounds;
        if (this.mAIRSurface != null && isInTextEditingMode()) {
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
        refreshGlobalBounds();
        return panning;
    }

    public void resetGlobalBounds() {
        this.mGlobalBounds = this.mBounds;
        refreshGlobalBounds();
    }

    private void refreshGlobalBounds() {
        if (this.mView != null) {
            this.mView.post(new Runnable() { // from class: com.adobe.air.AndroidWebView.3
                @Override // java.lang.Runnable
                public void run() {
                    if (AndroidWebView.this.mView != null) {
                        RelativeLayout.LayoutParams params = new RelativeLayout.LayoutParams(AndroidWebView.this.mGlobalBounds.width(), AndroidWebView.this.mGlobalBounds.height());
                        params.leftMargin = AndroidWebView.this.mGlobalBounds.left;
                        params.topMargin = AndroidWebView.this.mGlobalBounds.top;
                        AndroidWebView.this.mView.setLayoutParams(params);
                        AndroidWebView.this.mView.requestLayout();
                    }
                }
            });
        }
    }

    public void adjustViewBounds(double x, double y, double width, double height) {
        this.mBounds = new Rect((int) x, (int) y, (int) (x + width), (int) (y + height));
        this.mGlobalBounds = this.mBounds;
        refreshGlobalBounds();
    }

    public void loadString(String data, String mimeType) {
        try {
            byte[] bytes = data.getBytes("utf-8");
            boolean hasBOM = bytes.length >= 3 && bytes[0] == 239 && bytes[1] == 187 && bytes[2] == 191;
            if (!hasBOM) {
                byte[] newBytes = new byte[bytes.length + 3];
                System.arraycopy(bytes, 0, newBytes, 3, bytes.length);
                newBytes[0] = -17;
                newBytes[1] = -69;
                newBytes[2] = -65;
                bytes = newBytes;
            }
            String data2 = Base64.encodeToString(bytes, 0, bytes.length, 2);
            this.mView.loadData(data2, "text/html", "base64");
        } catch (UnsupportedEncodingException e) {
        }
    }

    public void loadURL(String url) {
        if (url != null) {
            this.mView.loadUrl(url);
        }
    }

    public boolean onLocationChange(String url) {
        if (this.mInternalReference == 0) {
            return true;
        }
        this.mUrl = url;
        return dispatchLocationChange(this.mInternalReference);
    }

    private String decodeURL(String url) {
        try {
            String decoded = new String(URLUtil.decode(url.getBytes()));
            return decoded;
        } catch (IllegalArgumentException e) {
            return url;
        }
    }

    public boolean onLocationChanging(String url) {
        if (this.mInternalReference == 0) {
            return true;
        }
        return dispatchLocationChanging(this.mInternalReference, decodeURL(url));
    }

    public void onLoadComplete(String url) {
        if (this.mInternalReference != 0) {
            this.mUrl = url;
            dispatchLoadComplete(this.mInternalReference);
        }
    }

    public void onLoadError(String url, String error, int errorCode) {
        if (this.mInternalReference != 0) {
            this.mUrl = url;
            dispatchLoadError(this.mInternalReference, error, errorCode);
        }
    }

    public String getCurrentLocation() {
        String url = this.mUrl;
        if (url == null) {
            return "about:blank";
        }
        return decodeURL(url);
    }

    public String getPageTitle() {
        String title = this.mView.getTitle();
        if (title == null) {
            return "";
        }
        return title;
    }

    public void assignFocus(int focusDirection) {
        switch (focusDirection) {
            case 1:
                this.mView.requestFocus();
                break;
            case 2:
                this.mView.pageUp(true);
                this.mView.requestFocus(33);
                break;
            case 3:
                this.mView.pageDown(true);
                this.mView.requestFocus(TransportMediator.KEYCODE_MEDIA_RECORD);
                break;
        }
    }

    public void clearFocus() {
        this.mView.clearFocus();
        this.mAIRSurface.requestFocus();
    }

    public void setStageFocus(int direction) {
        this.mView.clearFocus();
        this.mAIRSurface.requestFocus(direction);
    }

    public Bitmap captureSnapshot(int width, int height) {
        Bitmap bitmap = null;
        if (width >= 0 && height >= 0 && (width != 0 || height != 0)) {
            Bitmap.Config config = Bitmap.Config.ARGB_8888;
            bitmap = Bitmap.createBitmap(width, height, config);
            Canvas canvas = new Canvas(bitmap);
            canvas.translate(-this.mView.getScrollX(), -this.mView.getScrollY());
            boolean isHorizontalScrollBarEnabled = this.mView.isHorizontalScrollBarEnabled();
            boolean isVerticalScrollBarEnabled = this.mView.isVerticalScrollBarEnabled();
            this.mView.setHorizontalScrollBarEnabled(false);
            this.mView.setVerticalScrollBarEnabled(false);
            try {
                this.mView.draw(canvas);
            } catch (Exception e) {
                Picture picture = this.mView.capturePicture();
                float scale = this.mView.getScale();
                canvas.scale(scale, scale);
                picture.draw(canvas);
            }
            this.mView.setHorizontalScrollBarEnabled(isHorizontalScrollBarEnabled);
            this.mView.setVerticalScrollBarEnabled(isVerticalScrollBarEnabled);
        }
        return bitmap;
    }

    public boolean isInTextEditingMode() {
        return this.mView.isInTextEditingMode();
    }
}
