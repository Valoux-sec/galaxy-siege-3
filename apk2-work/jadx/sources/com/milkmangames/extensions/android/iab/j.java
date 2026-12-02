package com.milkmangames.extensions.android.iab;

import c.m.x.a.iab.p;

/* JADX INFO: loaded from: classes.dex */
final class j implements c.m.x.a.iab.n {
    final /* synthetic */ i a;

    j(i iVar) {
        this.a = iVar;
    }

    @Override // c.m.x.a.iab.n
    public final void a(p pVar) {
        if (pVar.c()) {
            this.a.a(i.b, "");
        } else {
            this.a.a(i.a, pVar);
        }
    }
}
