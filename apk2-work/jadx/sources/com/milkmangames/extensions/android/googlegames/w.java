package com.milkmangames.extensions.android.googlegames;

import android.util.Log;
import com.adobe.fre.FREContext;
import com.adobe.fre.FREFunction;
import com.adobe.fre.FREObject;

/* JADX INFO: loaded from: classes.dex */
abstract class w implements FREFunction {
    protected a b;

    /* JADX INFO: renamed from: c, reason: collision with root package name */
    protected c.m.x.a.gpg29.e f17c;
    final /* synthetic */ a d;

    public w(a aVar) {
        this.d = aVar;
        this.b = aVar;
        this.f17c = this.b.a;
    }

    protected abstract FREObject a(FREObject[] fREObjectArr);

    @Override // com.adobe.fre.FREFunction
    public FREObject call(FREContext fREContext, FREObject[] fREObjectArr) {
        try {
            return a(fREObjectArr);
        } catch (Exception e) {
            Log.d("[MMGGPGEx]", "Call failed");
            Log.e("[MMGGPGEx]", e.getMessage());
            e.printStackTrace();
            return null;
        }
    }
}
