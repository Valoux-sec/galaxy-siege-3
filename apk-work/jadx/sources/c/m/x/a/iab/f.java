package c.m.x.a.iab;

import android.os.Handler;
import java.util.List;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class f implements Runnable {
    final /* synthetic */ boolean a;
    final /* synthetic */ List b;

    /* JADX INFO: renamed from: c, reason: collision with root package name */
    final /* synthetic */ Handler f10c;
    final /* synthetic */ o d;
    final /* synthetic */ d e;

    f(d dVar, boolean z, List list, Handler handler, o oVar) {
        this.e = dVar;
        this.a = z;
        this.b = list;
        this.f10c = handler;
        this.d = oVar;
    }

    @Override // java.lang.Runnable
    public final void run() {
        p pVar = new p(0, "Inventory refresh successful.");
        q qVarA = null;
        try {
            qVarA = this.e.a(this.a, this.b);
        } catch (c e) {
            pVar = e.a();
        }
        this.e.c();
        this.f10c.post(new g(this, pVar, qVarA));
    }
}
