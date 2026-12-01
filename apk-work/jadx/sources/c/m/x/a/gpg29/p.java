package c.m.x.a.gpg29;

import com.google.android.gms.common.api.Result;
import com.google.android.gms.common.api.ResultCallback;
import com.google.android.gms.games.leaderboard.Leaderboard;
import com.google.android.gms.games.leaderboard.Leaderboards;
import java.util.Iterator;
import org.json.JSONArray;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class p implements ResultCallback<Leaderboards.LeaderboardMetadataResult> {
    final /* synthetic */ String a;
    final /* synthetic */ int b;

    /* JADX INFO: renamed from: c, reason: collision with root package name */
    final /* synthetic */ e f7c;

    p(e eVar, String str, int i) {
        this.f7c = eVar;
        this.a = str;
        this.b = i;
    }

    @Override // com.google.android.gms.common.api.ResultCallback
    public final /* synthetic */ void onResult(Result result) {
        Leaderboards.LeaderboardMetadataResult leaderboardMetadataResult = (Leaderboards.LeaderboardMetadataResult) result;
        JSONObject jSONObject = new JSONObject();
        q.a(jSONObject, "leaderboardId", this.a);
        q.a(jSONObject, "requestId", Integer.valueOf(this.b));
        int statusCode = leaderboardMetadataResult.getStatus().getStatusCode();
        if (statusCode != 0) {
            e.a(this.f7c, "LOAD_LEADERBOARD_METADATA_FAILED", statusCode, jSONObject);
            return;
        }
        JSONArray jSONArray = new JSONArray();
        Iterator<Leaderboard> it = leaderboardMetadataResult.getLeaderboards().iterator();
        while (it.hasNext()) {
            jSONArray.put(q.a(it.next()));
        }
        q.a(jSONObject, "leaderboards", jSONArray);
        this.f7c.a("LOAD_LEADERBOARD_METADATA_SUCCEEDED", jSONObject);
    }
}
