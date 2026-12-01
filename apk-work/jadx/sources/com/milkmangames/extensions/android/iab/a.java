package com.milkmangames.extensions.android.iab;

import android.util.Log;
import c.m.x.a.iab.u;
import com.adobe.fre.FREContext;
import java.util.Arrays;
import java.util.HashMap;
import java.util.Map;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class a extends FREContext {
    private i a;

    public static void a() {
        Log.d("[IABExtension]", "IAB.init");
    }

    public final void a(String str) {
        if (this.a != null) {
            Log.d("[IABExtension]", "Billing already initalized.");
            this.a.a(str);
        } else {
            Log.d("[IABExtension]", "Start Service Connection..");
            this.a = new i(getActivity(), new u(this));
            this.a.a(str);
            this.a.c();
        }
    }

    public final void a(String str, int i) {
        if (this.a == null) {
            return;
        }
        this.a.a(str, i);
    }

    public final void a(String str, String str2, String str3, int i) {
        if (this.a == null) {
            return;
        }
        this.a.a(str, str2, str3, i);
    }

    public final void a(boolean z, String str, int i) {
        if (this.a == null) {
            return;
        }
        Log.d("[IABExtension]", "Inventory Sku request '" + str + "'");
        this.a.a(z, Arrays.asList(str.split(",")), i);
    }

    public final void b() {
        if (this.a != null) {
            this.a.b();
        }
    }

    public final boolean c() {
        if (this.a == null) {
            return false;
        }
        return this.a.a();
    }

    @Override // com.adobe.fre.FREContext
    public final void dispose() {
        Log.d("[IABExtension]", "context disposal");
        b();
    }

    @Override // com.adobe.fre.FREContext
    public final Map getFunctions() {
        HashMap map = new HashMap();
        map.put("ffiInitIAB", new d(this, (byte) 0));
        map.put("ffiPurchaseItem", new f(this, (byte) 0));
        map.put("ffiLoadInventory", new e(this, (byte) 0));
        map.put("ffiShutdown", new g(this, (byte) 0));
        map.put("ffiStartBillingService", new h(this, (byte) 0));
        map.put("ffiAreSubscriptionsSupported", new b(this, (byte) 0));
        map.put("ffiConsumeItem", new c(this, (byte) 0));
        return map;
    }
}
