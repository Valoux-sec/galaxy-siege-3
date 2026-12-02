package com.milkmangames.extensions.android;

import android.util.Log;
import com.adobe.fre.FREContext;
import com.adobe.fre.FREFunction;
import com.adobe.fre.FREObject;

/* JADX INFO: loaded from: classes.dex */
final class e implements FREFunction {
    final /* synthetic */ a a;

    private e(a aVar) {
        this.a = aVar;
    }

    /* synthetic */ e(a aVar, byte b) {
        this(aVar);
    }

    @Override // com.adobe.fre.FREFunction
    public final FREObject call(FREContext fREContext, FREObject[] fREObjectArr) {
        try {
            this.a.a(fREObjectArr[0].getAsString(), fREObjectArr[1].getAsString(), fREObjectArr[2].getAsString(), fREObjectArr[3].getAsString(), fREObjectArr[4].getAsString(), fREObjectArr[5].getAsInt(), fREObjectArr[6].getAsInt(), fREObjectArr[7].getAsInt(), fREObjectArr[8].getAsInt());
            return null;
        } catch (Exception e) {
            Log.e("[RBExtension]", e.getMessage());
            return null;
        }
    }
}
