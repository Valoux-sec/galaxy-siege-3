package c.m.x.a.gpg29;

import com.google.android.gms.common.api.Result;
import com.google.android.gms.common.api.ResultCallback;
import com.google.android.gms.games.leaderboard.Leaderboard;
import com.google.android.gms.games.leaderboard.Leaderboards;
import java.util.Iterator;
import org.json.JSONArray;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class f implements ResultCallback<Leaderboards.LeaderboardMetadataResult> {
    final /* synthetic */ int a;
    final /* synthetic */ e b;

    f(e eVar, int i) {
        this.b = eVar;
        this.a = i;
    }

    @Override // com.google.android.gms.common.api.ResultCallback
    public final /* synthetic */ void onResult(Result result) {
        Leaderboards.LeaderboardMetadataResult leaderboardMetadataResult = (Leaderboards.LeaderboardMetadataResult) result;
        JSONObject jSONObject = new JSONObject();
        q.a(jSONObject, "requestId", Integer.valueOf(this.a));
        int statusCode = leaderboardMetadataResult.getStatus().getStatusCode();
        if (statusCode != 0) {
            e.a(this.b, "LOAD_LEADERBOARD_METADATA_FAILED", statusCode, jSONObject);
            return;
        }
        JSONArray jSONArray = new JSONArray();
        Iterator<Leaderboard> it = leaderboardMetadataResult.getLeaderboards().iterator();
        while (it.hasNext()) {
            jSONArray.put(q.a(it.next()));
        }
        q.a(jSONObject, "leaderboards", jSONArray);
        this.b.a("LOAD_LEADERBOARD_METADATA_SUCCEEDED", jSONObject);
    }
}
