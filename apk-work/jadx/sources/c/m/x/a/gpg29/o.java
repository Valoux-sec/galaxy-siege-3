package c.m.x.a.gpg29;

import com.google.android.gms.common.api.Result;
import com.google.android.gms.common.api.ResultCallback;
import com.google.android.gms.games.leaderboard.Leaderboards;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class o implements ResultCallback<Leaderboards.SubmitScoreResult> {
    final /* synthetic */ String a;
    final /* synthetic */ long b;

    /* JADX INFO: renamed from: c, reason: collision with root package name */
    final /* synthetic */ int f6c;
    final /* synthetic */ e d;

    o(e eVar, String str, long j, int i) {
        this.d = eVar;
        this.a = str;
        this.b = j;
        this.f6c = i;
    }

    @Override // com.google.android.gms.common.api.ResultCallback
    public final /* synthetic */ void onResult(Result result) {
        JSONObject jSONObject = new JSONObject();
        q.a(jSONObject, "leaderboardId", this.a);
        q.a(jSONObject, "score", Long.valueOf(this.b));
        q.a(jSONObject, "requestId", Integer.valueOf(this.f6c));
        int statusCode = ((Leaderboards.SubmitScoreResult) result).getStatus().getStatusCode();
        if (statusCode == 0) {
            this.d.a("SUBMIT_SCORE_SUCCEEDED", jSONObject);
        } else {
            e.a(this.d, "SUBMIT_SCORE_FAILED", statusCode, jSONObject);
        }
    }
}
