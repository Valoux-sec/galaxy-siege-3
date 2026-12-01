package c.m.x.a.iab;

import android.os.Handler;
import android.os.RemoteException;
import java.util.ArrayList;
import java.util.List;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class h implements Runnable {
    final /* synthetic */ List a;
    final /* synthetic */ k b;

    /* JADX INFO: renamed from: c, reason: collision with root package name */
    final /* synthetic */ Handler f12c;
    final /* synthetic */ l d = null;
    final /* synthetic */ d e;

    h(d dVar, List list, k kVar, Handler handler) {
        this.e = dVar;
        this.a = list;
        this.b = kVar;
        this.f12c = handler;
    }

    @Override // java.lang.Runnable
    public final void run() {
        ArrayList arrayList = new ArrayList();
        for (r rVar : this.a) {
            try {
                d dVar = this.e;
                dVar.b("consume");
                if (!rVar.a.equals("inapp")) {
                    throw new c(-1010, "Items of type '" + rVar.a + "' can't be consumed.");
                }
                try {
                    String str = rVar.h;
                    String str2 = rVar.d;
                    if (str == null || str.equals("")) {
                        dVar.d("Can't consume " + str2 + ". No token.");
                        throw new c(-1007, "PurchaseInfo is missing token for sku: " + str2 + " " + rVar);
                    }
                    dVar.c("Consuming sku: " + str2 + ", token: " + str);
                    int iB = dVar.h.b(3, dVar.g.getPackageName(), str);
                    if (iB != 0) {
                        dVar.c("Error consuming consuming sku " + str2 + ". " + d.a(iB));
                        throw new c(iB, "Error consuming sku " + str2);
                    }
                    dVar.c("Successfully consumed sku: " + str2);
                    arrayList.add(new p(0, "Successful consume of sku " + rVar.d));
                } catch (RemoteException e) {
                    throw new c(-1001, "Remote exception while consuming. PurchaseInfo: " + rVar, e);
                }
            } catch (c e2) {
                arrayList.add(e2.a());
            }
        }
        this.e.c();
        if (this.b != null) {
            this.f12c.post(new i(this, arrayList));
        }
        if (this.d != null) {
            this.f12c.post(new j(this, arrayList));
        }
    }
}
