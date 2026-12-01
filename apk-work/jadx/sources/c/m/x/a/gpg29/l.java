package c.m.x.a.gpg29;

import com.google.android.gms.common.api.Result;
import com.google.android.gms.common.api.ResultCallback;
import com.google.android.gms.games.achievement.Achievements;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class l implements ResultCallback<Achievements.UpdateAchievementResult> {
    final /* synthetic */ int a;
    final /* synthetic */ int b;

    /* JADX INFO: renamed from: c, reason: collision with root package name */
    final /* synthetic */ e f5c;

    l(e eVar, int i, int i2) {
        this.f5c = eVar;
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
            this.f5c.a("SET_ACHIEVEMENT_STEPS_SUCCEEDED", jSONObject);
        } else {
            e.a(this.f5c, "SET_ACHIEVEMENT_STEPS_FAILED", statusCode, jSONObject);
        }
    }
}
