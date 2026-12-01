package com.milkmangames.extensions.android.googlegames;

import android.util.Log;
import com.adobe.fre.FREContext;
import com.adobe.fre.FREFunction;
import java.util.HashMap;
import java.util.Map;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class a extends FREContext {
    private c.m.x.a.gpg29.e a;
    private c.m.x.a.gpg29.a b;

    protected static boolean a(String str) {
        return str == null || str.equals("") || str.equals(null);
    }

    public final void a(int i, boolean z) {
        Log.d("[MMGGPGEx]", "Adapt init");
        this.b = new c.m.x.a.gpg29.a(this);
        Log.d("[MMGGPGEx]", "Start plugin");
        this.a = new c.m.x.a.gpg29.e(getActivity(), this.b);
        Log.d("[MMGGPGEx]", "init plugin->" + z);
        this.a.a(i, z);
        Log.d("[MMGGPGEx]", "go.");
    }

    @Override // com.adobe.fre.FREContext
    public final void dispose() {
    }

    @Override // com.adobe.fre.FREContext
    public final Map<String, FREFunction> getFunctions() {
        HashMap map = new HashMap();
        map.put("ffiInitGPG", new b(this));
        map.put("ffiSignIn", new m(this));
        map.put("ffiIsSignedIn", new p(this));
        map.put("ffiLoadGamesAuthToken", new q(this));
        map.put("ffiSignOut", new r(this));
        map.put("ffiGetCurrentPlayerId", new s(this));
        map.put("ffiGetCurrentPlayerName", new t(this));
        map.put("ffiUnlockAchievement", new u(this));
        map.put("ffiIncrementAchievement", new v(this));
        map.put("ffiSetAchievementSteps", new c(this));
        map.put("ffiRevealAchievement", new d(this));
        map.put("ffiShowAchievements", new e(this));
        map.put("ffiLoadAchievements", new f(this));
        map.put("ffiSubmitScore", new g(this));
        map.put("ffiShowLeaderboard", new h(this));
        map.put("ffiShowAllLeaderboards", new i(this));
        map.put("ffiLoadLeaderboardMetadata", new j(this));
        map.put("ffiLoadTopScores", new k(this));
        map.put("ffiLoadPlayerCenteredScores", new l(this));
        map.put("ffiGetCurrentPlayerIconImageUrl", new n(this));
        map.put("ffiGetCurrentPlayerHiResImageUrl", new o(this));
        return map;
    }
}
