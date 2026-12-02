package c.m.x.a.iab;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/* JADX INFO: loaded from: classes.dex */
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
