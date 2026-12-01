package com.google.android.gms.ads.mediation;

import android.os.Bundle;
import android.view.View;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public abstract class NativeAdMapper {
    protected Bundle mExtras = new Bundle();
    protected boolean mOverrideClickHandling;
    protected boolean mOverrideImpressionRecording;

    public final Bundle getExtras() {
        return this.mExtras;
    }

    public final boolean getOverrideClickHandling() {
        return this.mOverrideClickHandling;
    }

    public final boolean getOverrideImpressionRecording() {
        return this.mOverrideImpressionRecording;
    }

    public void handleClick(View view) {
    }

    public void recordImpression() {
    }

    public final void setExtras(Bundle extras) {
        this.mExtras = extras;
    }

    public final void setOverrideClickHandling(boolean overrideClickHandling) {
        this.mOverrideClickHandling = overrideClickHandling;
    }

    public final void setOverrideImpressionRecording(boolean overrideImpressionRecording) {
        this.mOverrideImpressionRecording = overrideImpressionRecording;
    }

    public void trackView(View view) {
    }
}
