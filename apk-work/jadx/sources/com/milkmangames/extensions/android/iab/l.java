package com.milkmangames.extensions.android.iab;

import android.util.Log;
import c.m.x.a.iab.p;
import c.m.x.a.iab.r;
import com.google.android.gms.analytics.ecommerce.ProductAction;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class l implements c.m.x.a.iab.m {
    final /* synthetic */ int a;
    final /* synthetic */ String b;

    /* JADX INFO: renamed from: c, reason: collision with root package name */
    final /* synthetic */ i f19c;

    l(i iVar, int i, String str) {
        this.f19c = iVar;
        this.a = i;
        this.b = str;
    }

    @Override // c.m.x.a.iab.m
    public final void a(p pVar, r rVar) {
        if (pVar.d()) {
            String str = i.f;
            i iVar = this.f19c;
            int i = this.a;
            iVar.a(str, pVar, this.b);
            return;
        }
        Log.d(i.j, "Purchase->Update");
        i.a(this.f19c, rVar);
        JSONObject jSONObject = new JSONObject();
        JSONObject jSONObjectA = n.a(rVar);
        n.a(jSONObject, "requestId", Integer.valueOf(this.a));
        n.a(jSONObject, ProductAction.ACTION_PURCHASE, jSONObjectA);
        this.f19c.a(i.e, jSONObject.toString());
    }
}
