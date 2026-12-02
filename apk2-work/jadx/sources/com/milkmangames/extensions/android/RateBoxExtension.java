package com.milkmangames.extensions.android;

import com.adobe.fre.FREContext;
import com.adobe.fre.FREExtension;

/* JADX INFO: loaded from: classes.dex */
public class RateBoxExtension implements FREExtension {
    @Override // com.adobe.fre.FREExtension
    public FREContext createContext(String str) {
        return new a();
    }

    @Override // com.adobe.fre.FREExtension
    public void dispose() {
    }

    @Override // com.adobe.fre.FREExtension
    public void initialize() {
    }
}
