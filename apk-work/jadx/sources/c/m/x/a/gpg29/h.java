package c.m.x.a.gpg29;

import com.google.android.gms.common.api.Result;
import com.google.android.gms.common.api.ResultCallback;
import com.google.android.gms.games.leaderboard.LeaderboardScore;
import com.google.android.gms.games.leaderboard.Leaderboards;
import java.util.Iterator;
import org.json.JSONArray;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class h implements ResultCallback<Leaderboards.LoadScoresResult> {
    final /* synthetic */ String a;
    final /* synthetic */ int b;

    /* JADX INFO: renamed from: c, reason: collision with root package name */
    final /* synthetic */ int f3c;
    final /* synthetic */ boolean d;
    final /* synthetic */ int e;
    final /* synthetic */ e f;

    h(e eVar, String str, int i, int i2, boolean z, int i3) {
        this.f = eVar;
        this.a = str;
        this.b = i;
        this.f3c = i2;
        this.d = z;
        this.e = i3;
    }

    @Override // com.google.android.gms.common.api.ResultCallback
    public final /* synthetic */ void onResult(Result result) {
        Leaderboards.LoadScoresResult loadScoresResult = (Leaderboards.LoadScoresResult) result;
        JSONObject jSONObject = new JSONObject();
        q.a(jSONObject, "leaderboardId", this.a);
        q.a(jSONObject, "collection", Integer.valueOf(this.b));
        q.a(jSONObject, "maxResults", Integer.valueOf(this.f3c));
        q.a(jSONObject, "forceReload", Boolean.valueOf(this.d));
        q.a(jSONObject, "requestId", Integer.valueOf(this.e));
        int statusCode = loadScoresResult.getStatus().getStatusCode();
        if (statusCode != 0) {
            e.a(this.f, "LOAD_SCORES_FAILED", statusCode, jSONObject);
            return;
        }
        JSONArray jSONArray = new JSONArray();
        Iterator<LeaderboardScore> it = loadScoresResult.getScores().iterator();
        while (it.hasNext()) {
            jSONArray.put(q.a(it.next()));
        }
        q.a(jSONObject, "scores", jSONArray);
        this.f.a("LOAD_SCORES_SUCCEEDED", jSONObject);
    }
}
