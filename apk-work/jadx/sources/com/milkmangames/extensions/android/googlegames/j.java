package com.milkmangames.extensions.android.googlegames;

import com.adobe.fre.FREInvalidObjectException;
import com.adobe.fre.FREObject;
import com.adobe.fre.FRETypeMismatchException;
import com.adobe.fre.FREWrongThreadException;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class j extends w {
    final /* synthetic */ a a;

    /* JADX WARN: 'super' call moved to the top of the method (can break code semantics) */
    j(a aVar) {
        super(aVar);
        this.a = aVar;
    }

    @Override // com.milkmangames.extensions.android.googlegames.w
    protected final FREObject a(FREObject[] fREObjectArr) throws FREInvalidObjectException, FREWrongThreadException, FRETypeMismatchException {
        String asString = fREObjectArr[0].getAsString();
        int asInt = fREObjectArr[1].getAsInt();
        boolean asBool = fREObjectArr[2].getAsBool();
        a aVar = this.a;
        if (a.a(asString)) {
            this.a.a.c(asInt, asBool);
            return null;
        }
        this.a.a.a(asString, asInt, asBool);
        return null;
    }
}
