package com.milkmangames.extensions.android.googlegames;

import com.adobe.fre.FREContext;
import com.adobe.fre.FREExtension;

/* JADX INFO: loaded from: classes.dex */
public class GPGExtension implements FREExtension {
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
