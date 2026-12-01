package c.m.x.a.iab;

import android.app.Activity;
import com.adobe.air.wand.message.MessageManager;
import org.json.JSONException;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class x {
    public Activity m;
    z n;

    public x(Activity activity, z zVar) {
        this.m = activity;
        this.n = zVar;
    }

    public final void a(String str, String str2) {
        this.n.a(str, str2);
    }

    public final void a(String str, String str2, int i, JSONObject jSONObject) {
        String string = "{'errorId':-1000,'message':'parse failed'}";
        try {
            jSONObject.put("errorId", i);
            jSONObject.put(MessageManager.NAME_ERROR_MESSAGE, str2);
            string = jSONObject.toString();
        } catch (JSONException e) {
            e.printStackTrace();
        }
        a(str, string);
    }
}
