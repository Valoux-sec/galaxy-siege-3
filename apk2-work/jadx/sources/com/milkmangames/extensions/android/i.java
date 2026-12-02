package com.milkmangames.extensions.android;

import com.adobe.fre.FREContext;
import com.adobe.fre.FREFunction;
import com.adobe.fre.FREObject;

/* JADX INFO: loaded from: classes.dex */
final class i implements FREFunction {
    final /* synthetic */ a a;

    private i(a aVar) {
        this.a = aVar;
    }

    /* synthetic */ i(a aVar, byte b) {
        this(aVar);
    }

    @Override // com.adobe.fre.FREFunction
    public final FREObject call(FREContext fREContext, FREObject[] fREObjectArr) {
        this.a.b(false);
        return null;
    }
}
