package com.milkmangames.extensions.android.googlegames;

import com.adobe.fre.FREInvalidObjectException;
import com.adobe.fre.FREObject;
import com.adobe.fre.FRETypeMismatchException;
import com.adobe.fre.FREWrongThreadException;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class g extends w {
    final /* synthetic */ a a;

    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
    g(a aVar) {
        super(aVar);
        this.a = aVar;
    }

    @Override // com.milkmangames.extensions.android.googlegames.w
    protected final FREObject a(FREObject[] fREObjectArr) throws FREInvalidObjectException, FREWrongThreadException, FRETypeMismatchException {
        this.a.a.a(fREObjectArr[0].getAsString(), (long) fREObjectArr[1].getAsDouble(), fREObjectArr[2].getAsInt(), fREObjectArr[3].getAsString());
        return null;
    }
}
