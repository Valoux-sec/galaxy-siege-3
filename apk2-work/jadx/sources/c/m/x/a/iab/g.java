package c.m.x.a.iab;

/* JADX INFO: loaded from: classes.dex */
final class g implements Runnable {
    final /* synthetic */ p a;
    final /* synthetic */ q b;

    /* JADX INFO: renamed from: c, reason: collision with root package name */
    final /* synthetic */ f f11c;

    g(f fVar, p pVar, q qVar) {
        this.f11c = fVar;
        this.a = pVar;
        this.b = qVar;
    }

    @Override // java.lang.Runnable
    public final void run() {
        this.f11c.d.a(this.a, this.b);
    }
}
