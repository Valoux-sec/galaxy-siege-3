package com.milkmangames.extensions.android.iab;

import android.util.Log;
import com.adobe.fre.FREContext;
import com.adobe.fre.FREFunction;
import com.adobe.fre.FREObject;

/* JADX INFO: loaded from: classes.dex */
final class c implements FREFunction {
    final /* synthetic */ a a;

    private c(a aVar) {
        this.a = aVar;
    }

    /* synthetic */ c(a aVar, byte b) {
        this(aVar);
    }

    @Override // com.adobe.fre.FREFunction
    public final FREObject call(FREContext fREContext, FREObject[] fREObjectArr) {
        try {
            this.a.a(fREObjectArr[0].getAsString(), fREObjectArr[1].getAsInt());
            return null;
        } catch (Exception e) {
            e.printStackTrace();
            Log.e("[IABExtension]", e.getMessage());
            return null;
        }
    }
}
