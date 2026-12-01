package com.milkmangames.extensions.android.googleservices;

import com.adobe.fre.FREContext;
import com.adobe.fre.FREExtension;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class GoogleServicesExtension implements FREExtension {
    @Override // com.adobe.fre.FREExtension
    public FREContext createContext(String arg0) {
        return new GoogleServicesExtensionContext();
    }

    @Override // com.adobe.fre.FREExtension
    public void dispose() {
    }

    @Override // com.adobe.fre.FREExtension
    public void initialize() {
    }
}
