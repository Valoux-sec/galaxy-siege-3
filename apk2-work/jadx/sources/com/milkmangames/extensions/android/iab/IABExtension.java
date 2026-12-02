package com.milkmangames.extensions.android.iab;

import com.adobe.fre.FREContext;
import com.adobe.fre.FREExtension;

/* JADX INFO: loaded from: classes.dex */
public class IABExtension implements FREExtension {
    private static a a;

    public static void main(String[] strArr) {
    }

    @Override // com.adobe.fre.FREExtension
    public FREContext createContext(String str) {
        a aVar = new a();
        a = aVar;
        return aVar;
    }

    @Override // com.adobe.fre.FREExtension
    public void dispose() {
        if (a != null) {
            a.b();
        }
    }

    @Override // com.adobe.fre.FREExtension
    public void initialize() {
    }
}
