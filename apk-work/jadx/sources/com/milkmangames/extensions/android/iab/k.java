package com.milkmangames.extensions.android.iab;

import android.util.Log;
import c.m.x.a.iab.o;
import c.m.x.a.iab.p;
import c.m.x.a.iab.q;
import c.m.x.a.iab.r;
import c.m.x.a.iab.t;
import com.google.android.gms.plus.PlusShare;
import org.json.JSONException;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class k implements o {
    final /* synthetic */ int a;
    final /* synthetic */ i b;

    k(i iVar, int i) {
        this.b = iVar;
        this.a = i;
    }

    @Override // c.m.x.a.iab.o
    public final void a(p pVar, q qVar) {
        if (pVar.d()) {
            Log.d(i.j, "query fail id=" + this.a);
            this.b.a(this.a, i.f18c, pVar);
            return;
        }
        JSONObject jSONObject = new JSONObject();
        JSONObject jSONObject2 = new JSONObject();
        JSONObject jSONObject3 = new JSONObject();
        for (t tVar : qVar.a().values()) {
            JSONObject jSONObject4 = new JSONObject();
            n.a(jSONObject4, "itemType", tVar.f());
            n.a(jSONObject4, "type", tVar.b());
            n.a(jSONObject4, "price", tVar.c());
            n.a(jSONObject4, PlusShare.KEY_CONTENT_DEEP_LINK_METADATA_TITLE, tVar.d());
            n.a(jSONObject4, PlusShare.KEY_CONTENT_DEEP_LINK_METADATA_DESCRIPTION, tVar.e());
            try {
                jSONObject4.put("priceAmountMicros", tVar.g());
            } catch (JSONException e) {
                Log.e(i.j, "no key priceAmountMicros");
            }
            n.a(jSONObject4, "priceCurrencyCode", tVar.h());
            n.a(jSONObject2, tVar.a(), jSONObject4);
        }
        for (r rVar : qVar.b().values()) {
            n.a(jSONObject3, rVar.d(), n.a(rVar));
            i.a(this.b, rVar);
        }
        n.a(jSONObject, "skus", jSONObject2);
        n.a(jSONObject, "purchases", jSONObject3);
        n.a(jSONObject, "requestId", Integer.valueOf(this.a));
        this.b.a(i.d, jSONObject.toString());
    }
}
