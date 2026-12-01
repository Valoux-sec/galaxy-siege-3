package c.m.x.a.iab;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class c extends Exception {
    p a;

    public c(int i, String str) {
        this(new p(i, str));
    }

    public c(int i, String str, Exception exc) {
        this(new p(i, str), exc);
    }

    private c(p pVar) {
        this(pVar, (Exception) null);
    }

    private c(p pVar, Exception exc) {
        super(pVar.b, exc);
        this.a = pVar;
    }

    public final p a() {
        return this.a;
    }
}
