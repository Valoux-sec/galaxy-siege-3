package com.adobe.air;

import android.app.Activity;
import android.content.Context;
import android.content.SharedPreferences;
import android.os.Build;
import android.os.Bundle;
import android.preference.PreferenceManager;
import android.webkit.WebBackForwardList;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AdobeAIR extends Activity {
    private static final String PROPERTY_INITIAL_LAUNCH = "initialLaunch";
    private static final String TAG = "Adobe AIR";
    private AdobeAIRWebView mGameListingWebView = null;
    public String DYNAMIC_URL = "https://www.adobe.com/airgames/5/";
    private Context mCtx = null;

    @Override // android.app.Activity
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        this.mCtx = this;
        if (isInitialLaunch()) {
            this.DYNAMIC_URL = AdobeAIRWebView.DYNAMIC_URL_CLOUDFRONT;
            updateSharedPrefForInitialLaunch();
        }
        this.mGameListingWebView = new AdobeAIRWebView(this.mCtx);
        this.mGameListingWebView.create();
        this.mGameListingWebView.loadUrl(this.DYNAMIC_URL);
        onNewIntent(getIntent());
    }

    private boolean isInitialLaunch() {
        SharedPreferences prefs = PreferenceManager.getDefaultSharedPreferences(getApplicationContext());
        return prefs.getBoolean(PROPERTY_INITIAL_LAUNCH, true);
    }

    private void updateSharedPrefForInitialLaunch() {
        SharedPreferences prefs = PreferenceManager.getDefaultSharedPreferences(getApplicationContext());
        SharedPreferences.Editor editor = prefs.edit();
        editor.putBoolean(PROPERTY_INITIAL_LAUNCH, false);
        editor.commit();
    }

    @Override // android.app.Activity
    public void onResume() {
        super.onResume();
        if (this.mGameListingWebView.isOffline()) {
            this.mGameListingWebView.setOffline(false);
            this.mGameListingWebView.loadUrl(this.DYNAMIC_URL);
        }
    }

    @Override // android.app.Activity
    public void onBackPressed() {
        int currentapiVersion = Build.VERSION.SDK_INT;
        if (currentapiVersion >= 12 && this.mGameListingWebView.canGoBack()) {
            boolean gotoPrevHistItem = true;
            WebBackForwardList history = this.mGameListingWebView.copyBackForwardList();
            int curIndex = history.getCurrentIndex();
            if (curIndex > 0) {
                String prevHistItem = history.getItemAtIndex(curIndex - 1).getUrl();
                if (this.DYNAMIC_URL.equals(prevHistItem)) {
                    gotoPrevHistItem = false;
                }
            }
            if (gotoPrevHistItem) {
                this.mGameListingWebView.goBack();
                return;
            }
        }
        super.onBackPressed();
    }
}
