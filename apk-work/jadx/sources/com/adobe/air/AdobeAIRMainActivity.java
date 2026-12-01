package com.adobe.air;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Bundle;
import android.preference.PreferenceManager;
import android.provider.Settings;
import com.google.android.gms.analytics.GoogleAnalytics;
import com.google.android.gms.analytics.HitBuilders;
import com.google.android.gms.analytics.Tracker;
import com.google.android.gms.common.GooglePlayServicesUtil;
import java.util.Date;
import java.util.Map;
import java.util.Random;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AdobeAIRMainActivity extends Activity implements AndroidGcmResultReceiver.Receiver {
    private static final String AIR_PROPERTIES_URL = "airPropertiesUrl";
    public static final String ENABLE_MY_GAMES = "EnableMyGames";
    private static final String MSG_ID = "msgId";
    private static final String NEW_UI_ANALYTICS_URL = "http://www.adobe.com/airgames/3/";
    private static final String NOTIFICATION_ANALYTICS_URL = "https://www.adobe.com/gamepreview/?game=notification/notificationClicked.html_";
    private static final int PLAY_SERVICES_RESOLUTION_REQUEST = 9000;
    public static final String PROPERTY_DEFAULT_ACTIVITY = "AIRDefaultActivity";
    private static final String PROPERTY_ENABLE_MY_GAMES_PERCENTAGE = "MyGamesPercentage";
    private static final String PROPERTY_FIRST_LAUNCH = "firstLaunch";
    private static final String PROPERTY_ID = "UA-54849355-1";
    private static final String PROPERTY_NEW_UI_PERCENTAGE = "NewUIPercentage";
    private static final String PROPERTY_RANDOM_NO = "AirRandomNumber";
    public static long RATE_LIMIT = 86400000;
    public static final String RESULT_RECEIVER = "resultReceiver";
    private static final String TAG = "AdobeAIRMainActivity";
    private int mRandomNumber;
    private Context mCtx = null;
    private int mNewUIThreshold = 100;
    private int mEnableMyGamesThreshold = 100;
    private String mAirPropsFileUrl = "http://s3-us-west-1.amazonaws.com/gamepreview/prod/airandroid/air.properties";
    private boolean mIsNewUISupported = false;
    private boolean mIsGameListDefaultActivity = true;
    private AndroidGcmResultReceiver mReceiver = null;
    private AdobeAIRWebView mNotificationWebView = null;
    private AdobeAIRWebView mAnalyticsWebView = null;
    private Tracker mTracker = null;

    @Override // android.app.Activity
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        this.mCtx = this;
        copyActivityLevelPrefsToApplicationLevel();
        verifyNewUISupport();
        Tracker t = getTracker();
        t.setScreenName(TAG);
        t.send(new HitBuilders.AppViewBuilder().build());
        Intent shakeIntent = new Intent(this, (Class<?>) ShakeListenerService.class);
        startService(shakeIntent);
        Intent staticActicityPage = new Intent(this, (Class<?>) StaticPageActivity.class);
        startActivity(staticActicityPage);
    }

    private void copyActivityLevelPrefsToApplicationLevel() {
        SharedPreferences destPrefs = PreferenceManager.getDefaultSharedPreferences(this.mCtx);
        SharedPreferences.Editor editor = destPrefs.edit();
        SharedPreferences sourcePrefs = getSharedPreferences(AdobeAIR.class.getSimpleName(), 0);
        Map<String, ?> allEntries = sourcePrefs.getAll();
        for (Map.Entry<String, ?> entry : allEntries.entrySet()) {
            Object value = entry.getValue();
            if (value instanceof String) {
                editor.putString(entry.getKey(), value.toString());
            } else if (value instanceof Long) {
                editor.putLong(entry.getKey(), ((Long) value).longValue());
            } else if (value instanceof Integer) {
                editor.putInt(entry.getKey(), ((Integer) value).intValue());
            } else if (value instanceof Boolean) {
                editor.putBoolean(entry.getKey(), ((Boolean) value).booleanValue());
            }
        }
        editor.commit();
        SharedPreferences.Editor editor2 = sourcePrefs.edit();
        editor2.clear();
        editor2.commit();
    }

    @Override // android.app.Activity
    public void onNewIntent(Intent intent) {
    }

    @Override // android.app.Activity
    public void onBackPressed() {
    }

    private void updateSharedPrefForDefaultActivity() {
    }

    private void verifyNewUISupport() {
        if (Build.VERSION.SDK_INT >= 10) {
            this.mIsNewUISupported = true;
        }
    }

    private int generateRandomNumber() throws NumberFormatException {
        Random randomGen;
        String androidIdStr = Settings.Secure.getString(getApplicationContext().getContentResolver(), "android_id");
        if (androidIdStr == null) {
            randomGen = new Random();
        } else {
            Date today = new Date();
            randomGen = new Random(((long) androidIdStr.hashCode()) + today.getTime());
        }
        int randomNumber = randomGen.nextInt(100);
        return randomNumber;
    }

    @Override // com.adobe.air.AndroidGcmResultReceiver.Receiver
    public void onReceiveResult(int resultCode, Bundle resultData) {
        GooglePlayServicesUtil.getErrorDialog(resultCode, (Activity) this.mCtx, PLAY_SERVICES_RESOLUTION_REQUEST).show();
    }

    private void configureTestEnv() {
        String fileUrl;
        try {
            Bundle metadataBundle = getPackageManager().getActivityInfo(getComponentName(), 128).metaData;
            if (metadataBundle != null && (fileUrl = metadataBundle.getString(AIR_PROPERTIES_URL)) != null && !fileUrl.isEmpty()) {
                this.mAirPropsFileUrl = fileUrl;
            }
        } catch (PackageManager.NameNotFoundException e) {
        } catch (NullPointerException e2) {
        }
    }

    private synchronized Tracker getTracker() {
        if (this.mTracker == null) {
            GoogleAnalytics analytics = GoogleAnalytics.getInstance(this);
            analytics.enableAutoActivityReports(getApplication());
            this.mTracker = analytics.newTracker(PROPERTY_ID);
        }
        return this.mTracker;
    }

    @Override // android.app.Activity
    protected void onStart() {
        super.onStart();
        GoogleAnalytics.getInstance(this).reportActivityStart(this);
    }

    @Override // android.app.Activity
    protected void onStop() {
        super.onStop();
        GoogleAnalytics.getInstance(this).reportActivityStop(this);
    }
}
