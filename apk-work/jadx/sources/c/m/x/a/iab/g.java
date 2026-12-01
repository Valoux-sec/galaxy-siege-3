package c.m.x.a.iab;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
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
