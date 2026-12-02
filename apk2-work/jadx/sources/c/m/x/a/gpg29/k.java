package c.m.x.a.gpg29;

import com.google.android.gms.common.api.Result;
import com.google.android.gms.common.api.ResultCallback;
import com.google.android.gms.games.achievement.Achievements;
import org.json.JSONObject;

/* JADX INFO: loaded from: classes.dex */
final class k implements ResultCallback<Achievements.UpdateAchievementResult> {
    final /* synthetic */ int a;
    final /* synthetic */ int b;

    /* JADX INFO: renamed from: c, reason: collision with root package name */
    final /* synthetic */ e f4c;

    k(e eVar, int i, int i2) {
        this.f4c = eVar;
        this.a = i;
        this.b = i2;
    }

    @Override // com.google.android.gms.common.api.ResultCallback
    public final /* synthetic */ void onResult(Result result) {
        Achievements.UpdateAchievementResult updateAchievementResult = (Achievements.UpdateAchievementResult) result;
        JSONObject jSONObject = new JSONObject();
        q.a(jSONObject, "achievementId", updateAchievementResult.getAchievementId());
        q.a(jSONObject, "numSteps", Integer.valueOf(this.a));
        q.a(jSONObject, "requestId", Integer.valueOf(this.b));
        int statusCode = updateAchievementResult.getStatus().getStatusCode();
        if (statusCode == 0) {
            this.f4c.a("INCREMENT_ACHIEVEMENT_SUCCEEDED", jSONObject);
        } else {
            e.a(this.f4c, "INCREMENT_ACHIEVEMENT_FAILED", statusCode, jSONObject);
        }
    }
}
