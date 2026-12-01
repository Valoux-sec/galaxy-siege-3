package c.m.x.a.iab;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class q {
    Map a = new HashMap();
    Map b = new HashMap();

    q() {
    }

    final List a(String str) {
        ArrayList arrayList = new ArrayList();
        for (r rVar : this.b.values()) {
            if (rVar.a.equals(str)) {
                arrayList.add(rVar.d);
            }
        }
        return arrayList;
    }

    public final Map a() {
        return this.a;
    }

    public final Map b() {
        return this.b;
    }
}
