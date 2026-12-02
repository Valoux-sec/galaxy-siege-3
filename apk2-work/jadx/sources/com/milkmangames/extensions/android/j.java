package com.milkmangames.extensions.android;

import com.adobe.fre.FREContext;
import com.adobe.fre.FREFunction;
import com.adobe.fre.FREObject;

/* JADX INFO: loaded from: classes.dex */
final class j implements FREFunction {
    final /* synthetic */ a a;

    private j(a aVar) {
        this.a = aVar;
    }

    /* synthetic */ j(a aVar, byte b) {
        this(aVar);
    }

    @Override // com.adobe.fre.FREFunction
    public final FREObject call(FREContext fREContext, FREObject[] fREObjectArr) {
        this.a.f();
        return null;
    }
}
