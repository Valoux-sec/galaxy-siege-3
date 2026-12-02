package com.milkmangames.extensions.android;

import com.adobe.fre.FREContext;
import com.adobe.fre.FREFunction;
import com.adobe.fre.FREObject;

/* JADX INFO: loaded from: classes.dex */
final class f implements FREFunction {
    final /* synthetic */ a a;

    private f(a aVar) {
        this.a = aVar;
    }

    /* synthetic */ f(a aVar, byte b) {
        this(aVar);
    }

    @Override // com.adobe.fre.FREFunction
    public final FREObject call(FREContext fREContext, FREObject[] fREObjectArr) {
        this.a.h();
        return null;
    }
}
