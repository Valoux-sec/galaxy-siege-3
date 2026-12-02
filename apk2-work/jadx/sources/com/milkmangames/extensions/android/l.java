package com.milkmangames.extensions.android;

import android.util.Log;
import com.adobe.fre.FREContext;
import com.adobe.fre.FREFunction;
import com.adobe.fre.FREObject;

/* JADX INFO: loaded from: classes.dex */
final class l implements FREFunction {
    final /* synthetic */ a a;

    private l(a aVar) {
        this.a = aVar;
    }

    /* synthetic */ l(a aVar, byte b) {
        this(aVar);
    }

    @Override // com.adobe.fre.FREFunction
    public final FREObject call(FREContext fREContext, FREObject[] fREObjectArr) {
        try {
            this.a.a(fREObjectArr[0].getAsString());
            return null;
        } catch (Exception e) {
            Log.e("[RBExtension]", e.getMessage());
            return null;
        }
    }
}
