package c.m.x.a.iab;

import java.util.List;

/* JADX INFO: loaded from: classes.dex */
final class i implements Runnable {
    final /* synthetic */ List a;
    final /* synthetic */ h b;

    i(h hVar, List list) {
        this.b = hVar;
        this.a = list;
    }

    @Override // java.lang.Runnable
    public final void run() {
        this.b.b.a((r) this.b.a.get(0), (p) this.a.get(0));
    }
}
