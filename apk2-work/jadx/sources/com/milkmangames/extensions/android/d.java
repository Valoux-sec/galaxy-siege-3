package com.milkmangames.extensions.android;

import android.util.Log;
import com.adobe.fre.FREContext;
import com.adobe.fre.FREFunction;
import com.adobe.fre.FREObject;

/* JADX INFO: loaded from: classes.dex */
final class d implements FREFunction {
    final /* synthetic */ a a;

    private d(a aVar) {
        this.a = aVar;
    }

    /* synthetic */ d(a aVar, byte b) {
        this(aVar);
    }

    @Override // com.adobe.fre.FREFunction
    public final FREObject call(FREContext fREContext, FREObject[] fREObjectArr) {
        try {
            return FREObject.newObject(this.a.e());
        } catch (Exception e) {
            Log.e("[RBExtension]", "Thread Exception");
            return null;
        }
    }
}
