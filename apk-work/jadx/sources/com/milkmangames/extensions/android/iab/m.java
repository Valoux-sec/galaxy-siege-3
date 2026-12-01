package com.milkmangames.extensions.android.iab;

import c.m.x.a.iab.p;
import c.m.x.a.iab.r;
import com.google.android.gms.analytics.ecommerce.ProductAction;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class m implements c.m.x.a.iab.k {
    final /* synthetic */ int a;
    final /* synthetic */ String b;

    /* JADX INFO: renamed from: c, reason: collision with root package name */
    final /* synthetic */ i f20c;

    m(i iVar, int i, String str) {
        this.f20c = iVar;
        this.a = i;
        this.b = str;
    }

    @Override // c.m.x.a.iab.k
    public final void a(r rVar, p pVar) {
        if (pVar.d()) {
            i iVar = this.f20c;
            int i = this.a;
            iVar.a(i.h, pVar, this.b);
        } else {
            JSONObject jSONObject = new JSONObject();
            JSONObject jSONObjectA = n.a(rVar);
            n.a(jSONObject, "requestId", Integer.valueOf(this.a));
            n.a(jSONObject, "sku", (Object) this.b);
            n.a(jSONObject, ProductAction.ACTION_PURCHASE, jSONObjectA);
            this.f20c.a(i.g, jSONObject.toString());
        }
    }
}
