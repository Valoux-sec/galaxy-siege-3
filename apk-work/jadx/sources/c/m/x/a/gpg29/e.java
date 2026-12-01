package c.m.x.a.gpg29;

import android.annotation.TargetApi;
import android.app.Activity;
import android.app.Dialog;
import android.content.IntentSender;
import android.content.res.Configuration;
import android.os.Bundle;
import android.util.Log;
import com.adobe.air.wand.message.MessageManager;
import com.adobe.fre.FREBitmapData;
import com.google.android.gms.auth.GoogleAuthException;
import com.google.android.gms.auth.GoogleAuthUtil;
import com.google.android.gms.auth.UserRecoverableAuthException;
import com.google.android.gms.common.ConnectionResult;
import com.google.android.gms.common.GooglePlayServicesUtil;
import com.google.android.gms.common.api.GoogleApiClient;
import com.google.android.gms.games.Games;
import com.google.android.gms.games.GamesActivityResultCodes;
import com.google.android.gms.games.GamesStatusCodes;
import com.google.android.gms.location.places.PlacesStatusCodes;
import com.google.android.gms.wallet.WalletConstants;
import java.io.IOException;
import java.util.HashMap;
import java.util.Map;
import org.json.JSONException;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class e extends r implements s, GoogleApiClient.ConnectionCallbacks, GoogleApiClient.OnConnectionFailedListener {
    private static final HashMap<Integer, String> k;
    protected String a;
    protected GoogleApiClient b;

    /* JADX INFO: renamed from: c, reason: collision with root package name */
    protected boolean f1c;
    protected boolean d;
    protected boolean e;
    protected boolean f;
    protected int g;
    protected boolean h;
    private boolean l;
    private Map<String, FREBitmapData> m;

    static {
        HashMap<Integer, String> map = new HashMap<>();
        k = map;
        map.put(3002, "Cannot increment non-incremental achievement.");
        k.put(3001, "Unknown achievement Id.");
        k.put(3003, "Indicates that the incremental achievement was also unlocked when the call was made to increment the achievement.");
        k.put(3000, "An incremental achievement cannot be unlocked directly, so the call to unlock achievement failed.");
        k.put(8, "The developer has misconfigured their application in some way.");
        k.put(2, "The GamesClient is in an inconsistent state and must reconnect to the service to resolve the issue. Further calls to the service using the current connection are unlikely to succeed.");
        k.put(9, "The specified game ID was not recognized by the server.");
        k.put(1, "An unspecified error occurred; no more specific information is available. The device logs may provide additional data.");
        k.put(14, "Was interrupted while waiting for the result.");
        k.put(Integer.valueOf(GamesStatusCodes.STATUS_INVALID_REAL_TIME_ROOM_ID), "Constant indicating that real-time room ID provided by the user is not a valid or it is not currently active real-time room.");
        k.put(7, "The game is not licensed to the user. Further calls will return the same code.");
        k.put(Integer.valueOf(GamesStatusCodes.STATUS_MULTIPLAYER_ERROR_CREATION_NOT_ALLOWED), "The user is not allowed to create a new multiplayer game at this time. This could occur if the user has too many outstanding invitations already.");
        k.put(Integer.valueOf(GamesStatusCodes.STATUS_MULTIPLAYER_ERROR_NOT_TRUSTED_TESTER), "The user attempted to invite another user who was not authorized to see the game. This can occur if a trusted tester invites a user who is not a trusted tester while the game is unpublished. In this case, the invitations will not be sent.");
        k.put(4, "A network error occurred while attempting to retrieve fresh data, and no data was available locally.");
        k.put(5, "A network error occurred while attempting to modify data, but the data was successfully modified locally and will be updated on the network the next time the device is able to sync.");
        k.put(6, "A network error occurred while attempting to perform an operation that requires network access. The operation may be retried later.");
        k.put(3, "A network error occurred while attempting to retrieve fresh data, but some locally cached data was available. The data returned may be stale and/or incomplete.");
        k.put(0, "The operation was successful.");
        k.put(Integer.valueOf(GamesStatusCodes.STATUS_OPERATION_IN_FLIGHT), "Trying to start a join/create operation while another is already in flight.");
        k.put(Integer.valueOf(GamesStatusCodes.STATUS_PARTICIPANT_NOT_CONNECTED), "Constant indicating that the ID of the participant provided by the user is not currently connected to the client in the real-time room.");
        k.put(Integer.valueOf(GamesStatusCodes.STATUS_REAL_TIME_CONNECTION_FAILED), "Failed to initialize the network connection for a real-time room.");
        k.put(Integer.valueOf(GamesStatusCodes.STATUS_REAL_TIME_INACTIVE_ROOM), "The room is not currently active. This action cannot be performed on an inactive room.");
        k.put(Integer.valueOf(GamesStatusCodes.STATUS_REAL_TIME_MESSAGE_SEND_FAILED), "Failed to send message to the peer participant for a real-time room.");
        k.put(Integer.valueOf(GamesStatusCodes.STATUS_REAL_TIME_ROOM_NOT_JOINED), "Failed to send message to the peer participant for a real-time room, since the user has not joined the room.");
        k.put(2000, "Some of the batched network operations succeeded.");
        k.put(2001, "All of the request update operations attempted failed.");
        k.put(15, "The operation timed out while awaiting the result.");
    }

    public e(Activity activity, t tVar) {
        super(activity, tVar);
        this.a = null;
        this.f1c = false;
        this.d = false;
        this.e = false;
        this.f = false;
        this.g = 1;
        this.l = false;
        this.l = false;
        this.m = new HashMap();
        tVar.a(this);
        this.h = false;
    }

    static /* synthetic */ void a(e eVar, String str, int i, JSONObject jSONObject) {
        String string;
        String str2 = k.get(Integer.valueOf(i));
        if (str2 == null) {
            str2 = "Unknown Error";
        }
        try {
            jSONObject.put("errorId", i);
            jSONObject.put(MessageManager.NAME_ERROR_MESSAGE, str2);
            string = jSONObject.toString();
        } catch (JSONException e) {
            e.printStackTrace();
            string = "{'errorId':-1000,'message':'parse failed'}";
        }
        eVar.a(str, string);
    }

    @Override // c.m.x.a.gpg29.s
    public final void a(int i, int i2) {
        boolean z;
        String strA;
        Log.d("[MMGGGPlugin]", "AResult->");
        boolean z2 = i2 == 10001;
        if (i == 145145234) {
            a("ACHIEVEMENTS_VIEW_DISMISSED", "");
            z = z2;
        } else if (i == 145145235) {
            a("LEADERBOARD_VIEW_DISMISSED", "");
            z = z2;
        } else if (i == 145145236) {
            a("ALL_LEADERBOARDS_VIEW_DISMISSED", "");
            z = z2;
        } else {
            z = false;
        }
        if (i == 9001) {
            Log.d("[MMGGGPlugin]", "Activity result sign in, response=" + i2);
            this.e = false;
            this.f1c = false;
            if (i2 == -1) {
                this.b.connect();
            } else {
                switch (i2) {
                    case GamesActivityResultCodes.RESULT_SIGN_IN_FAILED /* 10002 */:
                        Activity activity = this.i;
                        strA = d.a(1);
                        break;
                    case GamesActivityResultCodes.RESULT_LICENSE_FAILED /* 10003 */:
                        Activity activity2 = this.i;
                        strA = d.a(3);
                        break;
                    case GamesActivityResultCodes.RESULT_APP_MISCONFIGURED /* 10004 */:
                        Activity activity3 = this.i;
                        strA = d.a(2);
                        break;
                    default:
                        i2 = -1;
                        strA = "There was a problem with sign in.  Please try again later.";
                        break;
                }
                this.l = false;
                this.f = false;
                a("SIGN_IN_FAILED", strA, i2);
            }
        }
        if (z) {
            Log.d("[MMGGGPlugin]", "State change during view display: reset connection.");
            if (this.b != null) {
                this.b.disconnect();
                this.f = false;
                if (this.l) {
                    Log.d("[MMGGGPlugin]", "ICS->LASTSTATE");
                    a("SIGNED_OUT", "");
                } else {
                    Log.d("[MMGGGPlugin]", "ICS->NOSTATE");
                }
                this.l = a();
            }
        }
    }

    public final void a(int i, boolean z) {
        int i2 = this.g;
        Games.GamesOptions gamesOptionsBuild = Games.GamesOptions.builder().setShowConnectingPopup(!z).build();
        Log.d("[MMGGGPlugin]", "Set gOptions showConnecting=" + (!z));
        Log.d("[MMGGGPlugin]", "ACTIVITY: " + this.i);
        Log.d("[MMGGGPlugin]", "PRE API:");
        try {
            Log.d("[MMGGGPlugin]", "Builder instance.");
            GoogleApiClient.Builder builder = new GoogleApiClient.Builder(this.i);
            Log.d("[MMGGGPlugin]", "Builder is: " + builder);
            builder.addConnectionCallbacks(this).addOnConnectionFailedListener(this).addApi(Games.API, gamesOptionsBuild).addScope(Games.SCOPE_GAMES);
            Log.d("[MMGGGPlugin]", "Post api");
            builder.setViewForPopups(this.i.getWindow().getDecorView());
            Log.d("[MMGGGPlugin]", "Prebuild");
            this.b = builder.build();
            Log.d("[MMGGGPlugin]", "did build");
        } catch (Exception e) {
            Log.e("[MMGGGPlugin]", "Exception during construction");
            e.printStackTrace();
        }
        Log.d("[MMGGGPlugin]", "POST CLIENT: " + this.b);
        this.d = i > 0;
        Log.d("[MMGGGPlugin]", "PRECONNECT");
        try {
            this.b.connect();
        } catch (Exception e2) {
            Log.d("[MMGGGPlugin]", "CONNECT EXCEPT! " + e2.getLocalizedMessage());
            e2.printStackTrace();
        }
        Log.d("[MMGGGPlugin]", "POSTCONNECT");
    }

    @Override // c.m.x.a.gpg29.s
    public final void a(Configuration configuration) {
        Log.d("[MMGGGPlugin]", "CONFIG NOW:" + configuration.orientation);
    }

    @TargetApi(3)
    public final void a(String str) {
        this.a = str;
        new i(this).execute(null);
    }

    public final void a(String str, int i) {
        Games.Achievements.unlockImmediate(this.b, str).setResultCallback(new j(this, i));
    }

    public final void a(String str, int i, int i2) {
        Games.Achievements.incrementImmediate(this.b, str, i).setResultCallback(new k(this, i, i2));
    }

    public final void a(String str, int i, int i2, int i3, boolean z, int i4) {
        Games.Leaderboards.loadTopScores(this.b, str, i, i2, i3, z).setResultCallback(new g(this, str, i2, i3, z, i4));
    }

    public final void a(String str, int i, boolean z) {
        Games.Leaderboards.loadLeaderboardMetadata(this.b, str, z).setResultCallback(new p(this, str, i));
    }

    public final void a(String str, long j, int i, String str2) {
        Games.Leaderboards.submitScoreImmediate(this.b, str, j, str2).setResultCallback(new o(this, str, j, i));
    }

    public final boolean a() {
        if (this.b == null) {
            return false;
        }
        return this.b.isConnected();
    }

    public final void b() {
        if (a()) {
            return;
        }
        this.e = true;
        this.l = false;
        this.b.connect();
    }

    public final void b(int i, boolean z) {
        Games.Achievements.load(this.b, z).setResultCallback(new n(this, i));
    }

    public final void b(String str) {
        this.i.startActivityForResult(Games.Leaderboards.getLeaderboardIntent(this.b, str), 145145235);
    }

    public final void b(String str, int i) {
        Games.Achievements.revealImmediate(this.b, str).setResultCallback(new m(this, i));
    }

    public final void b(String str, int i, int i2) {
        Games.Achievements.setStepsImmediate(this.b, str, i).setResultCallback(new l(this, i, i2));
    }

    public final void b(String str, int i, int i2, int i3, boolean z, int i4) {
        Games.Leaderboards.loadPlayerCenteredScores(this.b, str, i, i2, i3, z).setResultCallback(new h(this, str, i2, i3, z, i4));
    }

    public final void c() {
        this.e = false;
        Games.signOut(this.b);
        this.b.disconnect();
        this.f = false;
        this.l = false;
        a("SIGNED_OUT", "");
    }

    public final void c(int i, boolean z) {
        Games.Leaderboards.loadLeaderboardMetadata(this.b, z).setResultCallback(new f(this, i));
    }

    public final String d() {
        return !a() ? "" : Games.Players.getCurrentPlayerId(this.b);
    }

    public final String e() {
        if (a()) {
            return Games.Players.getCurrentPlayer(this.b).getIconImageUrl();
        }
        return null;
    }

    public final String f() {
        if (a()) {
            return Games.Players.getCurrentPlayer(this.b).getHiResImageUrl();
        }
        return null;
    }

    public final String g() {
        return !a() ? "" : Games.Players.getCurrentPlayer(this.b).getDisplayName();
    }

    public final String h() {
        if (!a()) {
            a("LOAD_AUTH_TOKEN_FAILED", "Not signed in", WalletConstants.ERROR_CODE_INVALID_PARAMETERS);
            return null;
        }
        String token = "";
        String str = (this.a == null || this.a.equals("")) ? "oauth2: https://www.googleapis.com/auth/games" : this.a;
        try {
            Log.d("[MMGGGPlugin]", "try get token...oo");
            token = GoogleAuthUtil.getToken(this.i, Games.getCurrentAccountName(this.b), str);
        } catch (UserRecoverableAuthException e) {
            e.printStackTrace();
        } catch (GoogleAuthException e2) {
            a("LOAD_AUTH_TOKEN_FAILED", e2.getLocalizedMessage(), 2001);
            e2.printStackTrace();
        } catch (IOException e3) {
            a("LOAD_AUTH_TOKEN_FAILED", "IO Error", 2000);
            e3.printStackTrace();
        }
        Log.d("[MMGGGPlugin]", "Got token:" + token);
        JSONObject jSONObject = new JSONObject();
        q.a(jSONObject, "token", token);
        a("LOAD_AUTH_TOKEN_SUCCEEDED", jSONObject);
        return token;
    }

    public final void i() {
        this.i.startActivityForResult(Games.Achievements.getAchievementsIntent(this.b), 145145234);
    }

    public final void j() {
        this.i.startActivityForResult(Games.Leaderboards.getAllLeaderboardsIntent(this.b), 145145236);
    }

    @Override // c.m.x.a.gpg29.s
    public final void k() {
        Log.d("[MMGGGPlugin]", "Container.onStarted");
    }

    @Override // c.m.x.a.gpg29.s
    public final void l() {
        Log.d("[MMGGGPlugin]", "Container.onRestarted");
        if (this.b != null) {
            this.b.connect();
        }
    }

    @Override // c.m.x.a.gpg29.s
    public final void m() {
        Log.d("[MMGGGPlugin]", "Container.onResumed");
    }

    @Override // c.m.x.a.gpg29.s
    public final void n() {
        Log.d("[MMGGGPlugin]", "Container.onPaused");
    }

    @Override // c.m.x.a.gpg29.s
    public final void o() {
        Log.d("[MMGGGPlugin]", "Container.onStopped");
        if (this.b == null || !this.b.isConnected()) {
            return;
        }
        this.b.disconnect();
    }

    @Override // com.google.android.gms.common.api.GoogleApiClient.ConnectionCallbacks
    public final void onConnected(Bundle bundle) {
        Log.d("[MMGGGPlugin]", "Connected! (sign in)");
        this.f = true;
        if (!this.l) {
            a("SIGN_IN_SUCCEEDED", "");
        }
        this.l = true;
    }

    @Override // com.google.android.gms.common.api.GoogleApiClient.OnConnectionFailedListener
    public final void onConnectionFailed(ConnectionResult connectionResult) {
        boolean z;
        Log.d("[MMGGGPlugin]", "Connection failed: " + connectionResult);
        if (this.f1c) {
            Log.d("[MMGGGPlugin]", "Already resolving.");
            return;
        }
        if (this.e || this.d) {
            Log.d("[MMGGGPlugin]", "Will resolve");
            this.d = false;
            this.e = false;
            if (connectionResult.hasResolution()) {
                try {
                    connectionResult.startResolutionForResult(this.i, PlacesStatusCodes.USAGE_LIMIT_EXCEEDED);
                    z = true;
                } catch (IntentSender.SendIntentException e) {
                    this.b.connect();
                    z = false;
                }
            } else {
                Dialog errorDialog = GooglePlayServicesUtil.getErrorDialog(connectionResult.getErrorCode(), this.i, PlacesStatusCodes.USAGE_LIMIT_EXCEEDED);
                if (errorDialog != null) {
                    errorDialog.show();
                } else {
                    a("SIGN_IN_FAILED", "There was an error with sign in.  Please try again later.", -1);
                }
                this.l = false;
                this.f = false;
                z = false;
            }
            this.f1c = z;
        }
        this.f = false;
    }

    @Override // com.google.android.gms.common.api.GoogleApiClient.ConnectionCallbacks
    public final void onConnectionSuspended(int i) {
        Log.d("[MMGGGPlugin]", "Connection suspended; reconnect.");
        this.b.connect();
    }

    @Override // c.m.x.a.gpg29.s
    public final void p() {
        Log.d("[MMGGGPlugin]", "Container.onDestroyed");
    }
}
