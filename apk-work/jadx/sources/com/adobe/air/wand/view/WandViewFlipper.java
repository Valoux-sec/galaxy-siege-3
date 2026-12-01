package com.adobe.air.wand.view;

import android.app.Activity;
import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.Typeface;
import android.util.AttributeSet;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageView;
import android.widget.TextView;
import android.widget.ViewFlipper;
import com.adobe.air.R;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class WandViewFlipper extends ViewFlipper implements WandView {
    private static final String ACTIVE_WIFI_ASSIST_MESSAGE = "Enter this PIN in the desktop game and press 'Connect'";
    private static final String DEFAULT_VIEW_FONT_ASSET = "AdobeClean-Light.ttf";
    private static final String INACTIVE_WIFI_ASSIST_MESSAGE = "Connect this device to WiFi to get the pairing PIN";
    private static final String LOG_TAG = "WandViewFlipper";
    private static final String PIN_TITLE = "PIN : ";
    private static final String TITLE_DESCRIPTION_STRING = "Use this device as a Wireless Gamepad";
    private CompanionView mCompanionView;
    private View mCompanionViewHolder;
    private int mCurrentViewIndex;
    private View mDefaultView;
    private WandView.Listener mListener;
    private TouchSensor mTouchSensor;

    public WandViewFlipper(Context context) {
        super(context);
        this.mCurrentViewIndex = 0;
        this.mDefaultView = null;
        this.mCompanionViewHolder = null;
        this.mCompanionView = null;
        this.mTouchSensor = null;
        this.mListener = null;
        initView(context);
    }

    public WandViewFlipper(Context context, AttributeSet attrs) {
        super(context, attrs);
        this.mCurrentViewIndex = 0;
        this.mDefaultView = null;
        this.mCompanionViewHolder = null;
        this.mCompanionView = null;
        this.mTouchSensor = null;
        this.mListener = null;
        initView(context);
    }

    private void initView(Context context) {
        this.mListener = null;
        try {
            setKeepScreenOn(true);
            LayoutInflater inflater = LayoutInflater.from(context);
            this.mDefaultView = inflater.inflate(R.layout.wand_default, (ViewGroup) null);
            this.mCompanionViewHolder = inflater.inflate(R.layout.wand_companion, (ViewGroup) null);
            this.mDefaultView.getBackground().setDither(true);
            TextView title = (TextView) this.mDefaultView.findViewById(R.id.title_string);
            Typeface font = Typeface.createFromAsset(context.getAssets(), DEFAULT_VIEW_FONT_ASSET);
            title.setTypeface(font);
            TextView token = (TextView) this.mDefaultView.findViewById(R.id.token_string);
            token.setTypeface(font);
            TextView tokenDesc = (TextView) this.mDefaultView.findViewById(R.id.token_desc);
            tokenDesc.setTypeface(font);
            TextView titleDesc = (TextView) this.mDefaultView.findViewById(R.id.title_desc);
            titleDesc.setTypeface(font);
            titleDesc.setText(TITLE_DESCRIPTION_STRING);
            addView(this.mDefaultView, 0);
            addView(this.mCompanionViewHolder, 1);
            this.mCompanionView = (CompanionView) this.mCompanionViewHolder.findViewById(R.id.companion_view);
            this.mTouchSensor = this.mCompanionView.getTouchSensor();
            this.mCurrentViewIndex = 0;
        } catch (Exception e) {
        }
    }

    @Override // com.adobe.air.wand.view.WandView
    public void setScreenOrientation(WandView.ScreenOrientation companionOrientation) throws Exception {
        int screenOrientation;
        switch (companionOrientation) {
            case LANDSCAPE:
                screenOrientation = 0;
                break;
            case PORTRAIT:
                screenOrientation = 1;
                break;
            case REVERSE_PORTRAIT:
                screenOrientation = 9;
                break;
            case REVERSE_LANDSCAPE:
                screenOrientation = 8;
                break;
            default:
                screenOrientation = -1;
                break;
        }
        Activity wandActivity = (Activity) getContext();
        if (wandActivity == null) {
            throw new IllegalArgumentException("Wand cannot find activity while loading companion.");
        }
        wandActivity.setRequestedOrientation(screenOrientation);
    }

    @Override // com.adobe.air.wand.view.WandView
    public void drawImage(Bitmap image) throws Exception {
        if (this.mCurrentViewIndex == 0) {
            throw new Exception("Companion view is not yet loaded.");
        }
        final ImageView skinView = (ImageView) this.mCompanionViewHolder.findViewById(R.id.skin);
        Bitmap tImage = Bitmap.createScaledBitmap(image, skinView.getWidth(), (image.getHeight() * skinView.getWidth()) / image.getWidth(), true);
        if (tImage != image) {
            image.recycle();
        }
        Bitmap image2 = tImage;
        int skinHeight = skinView.getHeight();
        int scaledHeight = image2.getHeight();
        if (scaledHeight > skinHeight) {
            Bitmap tImage2 = Bitmap.createBitmap(image2, 0, scaledHeight - skinHeight, skinView.getWidth(), skinView.getHeight());
            if (tImage2 != image2) {
                image2.recycle();
            }
            image2 = tImage2;
        }
        final Bitmap scaledImage = image2;
        ((Activity) getContext()).runOnUiThread(new Runnable() { // from class: com.adobe.air.wand.view.WandViewFlipper.1
            @Override // java.lang.Runnable
            public void run() {
                skinView.setImageBitmap(scaledImage);
            }
        });
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static String getTokenString(String token) {
        return PIN_TITLE + token;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public static String getTokenDesc(boolean wifiAvailable) {
        return wifiAvailable ? ACTIVE_WIFI_ASSIST_MESSAGE : INACTIVE_WIFI_ASSIST_MESSAGE;
    }

    @Override // com.adobe.air.wand.view.WandView
    public void loadDefaultView() throws Exception {
        ((Activity) getContext()).runOnUiThread(new Runnable() { // from class: com.adobe.air.wand.view.WandViewFlipper.2
            @Override // java.lang.Runnable
            public void run() {
                ImageView skinView = (ImageView) WandViewFlipper.this.mCompanionViewHolder.findViewById(R.id.skin);
                skinView.setImageResource(R.color.transparent);
                WandViewFlipper.this.mCurrentViewIndex = 0;
                String token = "";
                if (WandViewFlipper.this.mListener != null) {
                    token = WandViewFlipper.this.mListener.getConnectionToken();
                }
                if (!token.equals("")) {
                    token = WandViewFlipper.getTokenString(token);
                }
                TextView tokenView = (TextView) WandViewFlipper.this.mDefaultView.findViewById(R.id.token_string);
                tokenView.setText(token);
                TextView tokenDesc = (TextView) WandViewFlipper.this.mDefaultView.findViewById(R.id.token_desc);
                tokenDesc.setText(WandViewFlipper.getTokenDesc(WandViewFlipper.this.mListener.getConnectionToken().equals("") ? false : true));
                WandViewFlipper.this.setDisplayedChild(WandViewFlipper.this.mCurrentViewIndex);
            }
        });
    }

    @Override // com.adobe.air.wand.view.WandView
    public void loadCompanionView() throws Exception {
        if (this.mCurrentViewIndex != 1) {
            this.mCurrentViewIndex = 1;
            ((Activity) getContext()).runOnUiThread(new Runnable() { // from class: com.adobe.air.wand.view.WandViewFlipper.3
                @Override // java.lang.Runnable
                public void run() {
                    WandViewFlipper.this.setDisplayedChild(WandViewFlipper.this.mCurrentViewIndex);
                    try {
                        if (WandViewFlipper.this.mListener != null) {
                            WandViewFlipper.this.mListener.onLoadCompanion(((Activity) WandViewFlipper.this.getContext()).getResources().getConfiguration());
                        }
                    } catch (Exception e) {
                    }
                }
            });
        }
    }

    @Override // com.adobe.air.wand.view.WandView
    public void registerListener(WandView.Listener listener) throws Exception {
        if (this.mListener != null) {
            throw new Exception("View listener is already registered");
        }
        if (listener == null) {
            throw new Exception("Invalid view listener");
        }
        this.mListener = listener;
    }

    @Override // com.adobe.air.wand.view.WandView
    public void unregisterListener() {
        this.mListener = null;
    }

    @Override // com.adobe.air.wand.view.WandView
    public void updateConnectionToken(final String connectionToken) {
        if (this.mCurrentViewIndex != 1) {
            ((Activity) getContext()).runOnUiThread(new Runnable() { // from class: com.adobe.air.wand.view.WandViewFlipper.4
                @Override // java.lang.Runnable
                public void run() {
                    String token = "";
                    if (!connectionToken.equals("")) {
                        token = WandViewFlipper.getTokenString(connectionToken);
                    }
                    TextView tokenView = (TextView) WandViewFlipper.this.mDefaultView.findViewById(R.id.token_string);
                    tokenView.setText(token);
                    TextView tokenDesc = (TextView) WandViewFlipper.this.mDefaultView.findViewById(R.id.token_desc);
                    tokenDesc.setText(WandViewFlipper.getTokenDesc(!connectionToken.equals("")));
                }
            });
        }
    }

    @Override // com.adobe.air.wand.view.WandView
    public TouchSensor getTouchSensor() {
        return this.mTouchSensor;
    }
}
