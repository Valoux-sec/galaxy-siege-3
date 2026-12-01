package com.milkmangames.extensions.android.googlegames;

import android.util.Log;
import com.adobe.fre.FREObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class m extends w {
    final /* synthetic */ a a;

    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
    m(a aVar) {
        super(aVar);
        this.a = aVar;
    }

    @Override // com.milkmangames.extensions.android.googlegames.w
    protected final FREObject a(FREObject[] fREObjectArr) {
        Log.d("[MMGGPGEx]", "Internal sign in request--");
        try {
            Log.d("[MMGGPGEx]", "PLUGIN:");
            Log.d("[MMGGPGEx]", "Full plugin:");
            Log.d("[MMGGPGEx]", this.a.a.toString());
            this.a.a.b();
        } catch (Exception e) {
            Log.d("[MMGGPGEx]", "FAIL !");
            e.printStackTrace();
        }
        Log.d("[MMGGPGEx]", "Internal request began");
        return null;
    }
}
