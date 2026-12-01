package c.m.x.a.gpg29;

import com.google.android.gms.common.api.Result;
import com.google.android.gms.common.api.ResultCallback;
import com.google.android.gms.games.achievement.Achievement;
import com.google.android.gms.games.achievement.AchievementBuffer;
import com.google.android.gms.games.achievement.Achievements;
import com.google.android.gms.plus.PlusShare;
import org.json.JSONArray;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class n implements ResultCallback<Achievements.LoadAchievementsResult> {
    final /* synthetic */ int a;
    final /* synthetic */ e b;

    n(e eVar, int i) {
        this.b = eVar;
        this.a = i;
    }

    @Override // com.google.android.gms.common.api.ResultCallback
    public final /* synthetic */ void onResult(Result result) {
        int currentSteps;
        int totalSteps;
        Achievements.LoadAchievementsResult loadAchievementsResult = (Achievements.LoadAchievementsResult) result;
        JSONObject jSONObject = new JSONObject();
        q.a(jSONObject, "requestId", Integer.valueOf(this.a));
        int statusCode = loadAchievementsResult.getStatus().getStatusCode();
        if (statusCode != 0) {
            e.a(this.b, "LOAD_ACHIEVEMENTS_FAILED", statusCode, jSONObject);
            return;
        }
        AchievementBuffer achievements = loadAchievementsResult.getAchievements();
        JSONArray jSONArray = new JSONArray();
        for (Achievement achievement : achievements) {
            JSONObject jSONObject2 = new JSONObject();
            q.a(jSONObject2, "achievementId", achievement.getAchievementId());
            q.a(jSONObject2, PlusShare.KEY_CONTENT_DEEP_LINK_METADATA_DESCRIPTION, achievement.getDescription());
            q.a(jSONObject2, "name", achievement.getName());
            q.a(jSONObject2, "lastUpdated", Long.valueOf(achievement.getLastUpdatedTimestamp()));
            q.a(jSONObject2, "state", Integer.valueOf(achievement.getState()));
            int type = achievement.getType();
            if (type == 1) {
                totalSteps = achievement.getTotalSteps();
                currentSteps = achievement.getCurrentSteps();
            } else {
                currentSteps = 0;
                totalSteps = 0;
            }
            q.a(jSONObject2, "currentSteps", Integer.valueOf(currentSteps));
            q.a(jSONObject2, "totalSteps", Integer.valueOf(totalSteps));
            q.a(jSONObject2, "type", Integer.valueOf(type));
            jSONArray.put(jSONObject2);
        }
        q.a(jSONObject, "achievements", jSONArray);
        this.b.a("LOAD_ACHIEVEMENTS_SUCCEEDED", jSONObject);
    }
}
