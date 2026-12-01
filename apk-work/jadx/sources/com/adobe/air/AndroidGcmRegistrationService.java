package com.adobe.air;

import android.app.IntentService;
import android.content.ComponentName;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.location.Address;
import android.location.Geocoder;
import android.location.Location;
import android.location.LocationManager;
import android.os.AsyncTask;
import android.os.Build;
import android.os.Bundle;
import android.os.ResultReceiver;
import android.preference.PreferenceManager;
import android.util.Log;
import com.amazonaws.AmazonClientException;
import com.amazonaws.AmazonServiceException;
import com.amazonaws.auth.BasicAWSCredentials;
import com.amazonaws.regions.Region;
import com.amazonaws.regions.Regions;
import com.amazonaws.services.sns.AmazonSNS;
import com.amazonaws.services.sns.AmazonSNSClient;
import com.amazonaws.services.sns.model.CreatePlatformEndpointRequest;
import com.amazonaws.services.sns.model.CreatePlatformEndpointResult;
import com.amazonaws.services.sns.model.InternalErrorException;
import com.amazonaws.services.sns.model.InvalidParameterException;
import com.amazonaws.services.sns.model.SetEndpointAttributesRequest;
import com.google.android.gms.common.GooglePlayServicesUtil;
import com.google.android.gms.gcm.GoogleCloudMessaging;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AndroidGcmRegistrationService extends IntentService {
    private static final String CUSTOM_USER_DATA = "CustomUserData";
    private static final String ENABLED = "Enabled";
    private static final String ENABLE_LOGGING = "enableLogging";
    private static final int MAX_RETRIES = 10;
    private static final String PROPERTY_APP_VERSION = "appVersion";
    private static final String PROPERTY_ENDPOINT_ARN = "endpointArn";
    private static final String RATE_LIMIT = "rateLimit";
    private static final int RETRY_TIME = 300000;
    private static final String TAG = "AndroidGcmRegistrationService";
    private static final String TEST_ACCESS_KEY = "";
    private static final String TEST_APPLICATION_ARN = "arn:aws:sns:us-west-2:413177889857:app/GCM/airruntimetestapp";
    private static final String TEST_ENV = "testEnv";
    private static final String TEST_SECRET_KEY = "";
    private static final String TEST_SENDER_ID = "1078258869814";
    private static final String TOKEN = "Token";
    private AmazonSNS mClient;
    private boolean mEnableLogging;
    private String mEndpointArn;
    private GoogleCloudMessaging mGcm;
    private String mRegId;
    private ResultReceiver mResultReceiver;
    private int mRetryCount;
    private boolean mTestEnv;
    private static String SENDER_ID = "233437466354";
    private static String APPLICATION_ARN = "arn:aws:sns:us-west-2:502492504188:app/GCM/AdobeAIRGCM";
    private static String ACCESS_KEY = "";
    private static String SECRET_KEY = "";

    public AndroidGcmRegistrationService() {
        super(TAG);
        this.mRetryCount = 0;
        this.mRegId = null;
        this.mEndpointArn = null;
        this.mClient = null;
        this.mGcm = null;
        this.mResultReceiver = null;
        this.mEnableLogging = false;
        this.mTestEnv = false;
    }

    @Override // android.app.IntentService
    protected void onHandleIntent(Intent intent) {
        this.mResultReceiver = (ResultReceiver) intent.getParcelableExtra(AdobeAIRMainActivity.RESULT_RECEIVER);
        registerForNotifications();
    }

    private void registerForNotifications() {
        if (!isAppRegistered() && checkPlayServices()) {
            configureTestEnv();
            registerInBackground(0);
        }
    }

    private boolean checkPlayServices() {
        int resultCode = GooglePlayServicesUtil.isGooglePlayServicesAvailable(this);
        if (resultCode == 0) {
            return true;
        }
        if (GooglePlayServicesUtil.isUserRecoverableError(resultCode) && this.mResultReceiver != null) {
            this.mResultReceiver.send(resultCode, null);
        }
        return false;
    }

    private boolean isAppRegistered() {
        SharedPreferences prefs = PreferenceManager.getDefaultSharedPreferences(getApplicationContext());
        int registeredVersion = prefs.getInt(PROPERTY_APP_VERSION, Integer.MIN_VALUE);
        int currentVersion = getAppVersion();
        return registeredVersion != Integer.MIN_VALUE && registeredVersion == currentVersion;
    }

    private void configureTestEnv() {
        try {
            ComponentName serviceComponent = new ComponentName(this, getClass());
            Bundle bundle = getPackageManager().getServiceInfo(serviceComponent, 128).metaData;
            if (bundle != null) {
                this.mEnableLogging = bundle.getBoolean(ENABLE_LOGGING);
                this.mTestEnv = bundle.getBoolean(TEST_ENV);
                if (this.mTestEnv) {
                    SENDER_ID = TEST_SENDER_ID;
                    APPLICATION_ARN = TEST_APPLICATION_ARN;
                    ACCESS_KEY = "";
                    SECRET_KEY = "";
                    int rateLimit = bundle.getInt(RATE_LIMIT, Integer.MIN_VALUE);
                    if (rateLimit != Integer.MIN_VALUE) {
                        AdobeAIRMainActivity.RATE_LIMIT = rateLimit;
                    }
                }
            }
        } catch (PackageManager.NameNotFoundException e) {
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void registerInBackground(int sleepTime) {
        if (this.mRetryCount < 10) {
            if (sleepTime != 0) {
                this.mRetryCount++;
            }
            if (this.mGcm == null) {
                this.mGcm = GoogleCloudMessaging.getInstance(this);
            }
            AsyncTaskRunner runner = new AsyncTaskRunner();
            runner.execute(Integer.valueOf(sleepTime));
        }
    }

    private class AsyncTaskRunner extends AsyncTask<Integer, Void, Void> {
        private AsyncTaskRunner() {
        }

        /* JADX INFO: Access modifiers changed from: protected */
        @Override // android.os.AsyncTask
        public Void doInBackground(Integer... params) {
            try {
                Thread.sleep(params[0].intValue());
                AndroidGcmRegistrationService.this.mRegId = AndroidGcmRegistrationService.this.mGcm.register(AndroidGcmRegistrationService.SENDER_ID);
                if (AndroidGcmRegistrationService.this.mRegId == null) {
                    AndroidGcmRegistrationService.this.registerInBackground(AndroidGcmRegistrationService.RETRY_TIME);
                } else {
                    AndroidGcmRegistrationService.this.sendRegistrationIdToAws();
                }
                return null;
            } catch (Exception e) {
                AndroidGcmRegistrationService.this.registerInBackground(AndroidGcmRegistrationService.RETRY_TIME);
                return null;
            }
        }
    }

    private int getAppVersion() {
        try {
            PackageInfo packageInfo = getPackageManager().getPackageInfo(getPackageName(), 0);
            return packageInfo.versionCode;
        } catch (PackageManager.NameNotFoundException e) {
            return 0;
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void sendRegistrationIdToAws() {
        try {
            BasicAWSCredentials basicAWSCredentials = new BasicAWSCredentials(ACCESS_KEY, SECRET_KEY);
            Region region = Region.getRegion(Regions.US_WEST_2);
            this.mClient = new AmazonSNSClient(basicAWSCredentials);
            this.mClient.setRegion(region);
            try {
                try {
                    CreatePlatformEndpointRequest endpointRequest = new CreatePlatformEndpointRequest();
                    endpointRequest.setPlatformApplicationArn(APPLICATION_ARN);
                    endpointRequest.setToken(this.mRegId);
                    endpointRequest.setCustomUserData(getCustomData());
                    CreatePlatformEndpointResult endpointResponse = this.mClient.createPlatformEndpoint(endpointRequest);
                    if (endpointResponse != null && endpointResponse.getEndpointArn() != null) {
                        this.mEndpointArn = endpointResponse.getEndpointArn();
                        if (this.mEnableLogging) {
                            Log.i(TAG, "Creation EndpointArn = " + this.mEndpointArn);
                        }
                        updateSharedPref();
                    }
                } catch (InvalidParameterException e) {
                    updateEndpointAttributes();
                }
            } catch (InternalErrorException e2) {
                registerInBackground(RETRY_TIME);
            } catch (AmazonClientException e3) {
            } catch (AmazonServiceException e4) {
            }
        } catch (Exception e5) {
        }
    }

    private void updateEndpointAttributes() {
        try {
            SetEndpointAttributesRequest endpointAttributesRequest = new SetEndpointAttributesRequest();
            if (this.mEndpointArn == null) {
                SharedPreferences prefs = PreferenceManager.getDefaultSharedPreferences(getApplicationContext());
                this.mEndpointArn = prefs.getString(PROPERTY_ENDPOINT_ARN, "");
                if (this.mEnableLogging) {
                    Log.i(TAG, "Update EndpointArn = " + this.mEndpointArn);
                }
            }
            endpointAttributesRequest.setEndpointArn(this.mEndpointArn);
            Map<String, String> attributes = new HashMap<>();
            attributes.put(CUSTOM_USER_DATA, getCustomData());
            attributes.put(ENABLED, "true");
            attributes.put(TOKEN, this.mRegId);
            endpointAttributesRequest.setAttributes(attributes);
            this.mClient.setEndpointAttributes(endpointAttributesRequest);
            updateSharedPref();
        } catch (AmazonClientException e) {
        } catch (AmazonServiceException e2) {
        }
    }

    private String getCustomData() {
        try {
            JSONObject obj = new JSONObject();
            obj.put("osVersion", Build.VERSION.RELEASE);
            PackageInfo packageInfo = getPackageManager().getPackageInfo(getPackageName(), 0);
            obj.put("airVersion", packageInfo.versionName);
            String deviceInfo = Build.MODEL + "&" + Build.MANUFACTURER + "&" + Integer.toString(SystemCapabilities.GetScreenHRes(this)) + "&" + Integer.toString(SystemCapabilities.GetScreenVRes(this)) + "&" + Integer.toString(SystemCapabilities.GetScreenDPI(this));
            obj.put("deviceInfo", deviceInfo);
            Locale defaultLocale = Locale.getDefault();
            obj.put("locale", defaultLocale.toString());
            String location = defaultLocale.getDisplayCountry(Locale.ENGLISH);
            try {
                LocationManager locationManager = (LocationManager) getSystemService("location");
                boolean isNetworkEnabled = locationManager.isProviderEnabled("network");
                if (isNetworkEnabled) {
                    Location loc = locationManager.getLastKnownLocation("network");
                    Geocoder geocoder = new Geocoder(this, Locale.ENGLISH);
                    if (loc != null && geocoder != null && Geocoder.isPresent()) {
                        List<Address> addresses = geocoder.getFromLocation(loc.getLatitude(), loc.getLongitude(), 1);
                        location = addresses.get(0).getCountryName();
                    }
                }
            } catch (Exception e) {
            }
            obj.put("geo", location);
            String timestamp = String.valueOf(System.currentTimeMillis());
            obj.put("timestamp", timestamp);
            SharedPreferences prefs = PreferenceManager.getDefaultSharedPreferences(getApplicationContext());
            boolean isGameListingDefaultActivity = prefs.getBoolean(AdobeAIRMainActivity.PROPERTY_DEFAULT_ACTIVITY, true);
            if (isGameListingDefaultActivity) {
                obj.put(AdobeAIRMainActivity.PROPERTY_DEFAULT_ACTIVITY, "GL");
            } else {
                obj.put(AdobeAIRMainActivity.PROPERTY_DEFAULT_ACTIVITY, "PP");
            }
            return obj.toString();
        } catch (Exception e2) {
            return "";
        }
    }

    private void updateSharedPref() {
        SharedPreferences prefs = PreferenceManager.getDefaultSharedPreferences(getApplicationContext());
        int appVersion = getAppVersion();
        SharedPreferences.Editor editor = prefs.edit();
        editor.putInt(PROPERTY_APP_VERSION, appVersion);
        editor.putString(PROPERTY_ENDPOINT_ARN, this.mEndpointArn);
        editor.commit();
    }
}
