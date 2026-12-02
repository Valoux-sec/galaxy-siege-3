package c.m.x.a.gpg29;

import android.app.Activity;
import com.adobe.air.wand.message.MessageManager;
import org.json.JSONException;
import org.json.JSONObject;

/* JADX INFO: loaded from: classes.dex */
public class r {
    public Activity i;
    t j;

    public r(Activity activity, t tVar) {
        this.i = activity;
        this.j = tVar;
    }

    public final void a(String str, String str2) {
        this.j.a(str, str2);
    }

    public final void a(String str, String str2, int i) {
        JSONObject jSONObject = new JSONObject();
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

    public final void a(String str, JSONObject jSONObject) {
        a(str, jSONObject.toString());
    }
}
