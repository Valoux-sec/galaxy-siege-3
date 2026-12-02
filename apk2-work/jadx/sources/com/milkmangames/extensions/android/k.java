package com.milkmangames.extensions.android;

import android.util.Log;
import com.adobe.fre.FREContext;
import com.adobe.fre.FREFunction;
import com.adobe.fre.FREObject;

/* JADX INFO: loaded from: classes.dex */
final class k implements FREFunction {
    final /* synthetic */ a a;

    private k(a aVar) {
        this.a = aVar;
    }

    /* synthetic */ k(a aVar, byte b) {
        this(aVar);
    }

    @Override // com.adobe.fre.FREFunction
    public final FREObject call(FREContext fREContext, FREObject[] fREObjectArr) {
        try {
            this.a.a(fREObjectArr[0].getAsBool());
            return null;
        } catch (Exception e) {
            Log.e("[RBExtension]", e.getMessage());
            return null;
        }
    }
}
