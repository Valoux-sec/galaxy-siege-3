package c.m.x.a.gpg29;

import com.google.android.gms.common.api.Result;
import com.google.android.gms.common.api.ResultCallback;
import com.google.android.gms.games.achievement.Achievements;
import org.json.JSONObject;

/* JADX INFO: loaded from: classes.dex */
final class j implements ResultCallback<Achievements.UpdateAchievementResult> {
    final /* synthetic */ int a;
    final /* synthetic */ e b;

    j(e eVar, int i) {
        this.b = eVar;
        this.a = i;
    }

    @Override // com.google.android.gms.common.api.ResultCallback
    public final /* synthetic */ void onResult(Result result) {
        Achievements.UpdateAchievementResult updateAchievementResult = (Achievements.UpdateAchievementResult) result;
        JSONObject jSONObject = new JSONObject();
        q.a(jSONObject, "achievementId", updateAchievementResult.getAchievementId());
        q.a(jSONObject, "requestId", Integer.valueOf(this.a));
        int statusCode = updateAchievementResult.getStatus().getStatusCode();
        if (statusCode == 0) {
            this.b.a("UNLOCK_ACHIEVEMENT_SUCCEEDED", jSONObject);
        } else {
            e.a(this.b, "UNLOCK_ACHIEVEMENT_FAILED", statusCode, jSONObject);
        }
    }
}
