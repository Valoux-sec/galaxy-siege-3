package com.milkmangames.extensions.android.iab;

import android.util.Log;
import com.adobe.fre.FREContext;
import com.adobe.fre.FREFunction;
import com.adobe.fre.FREObject;

/* JADX INFO: loaded from: classes.dex */
final class h implements FREFunction {
    final /* synthetic */ a a;

    private h(a aVar) {
        this.a = aVar;
    }

    /* synthetic */ h(a aVar, byte b) {
        this(aVar);
    }

    @Override // com.adobe.fre.FREFunction
    public final FREObject call(FREContext fREContext, FREObject[] fREObjectArr) {
        try {
            this.a.a(fREObjectArr[0].getAsString());
            return null;
        } catch (Exception e) {
            Log.e("[IABExtension]", e.getMessage());
            return null;
        }
    }
}
