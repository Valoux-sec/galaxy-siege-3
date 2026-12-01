package com.adobe.air.utils;

import android.util.TimingLogger;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class PerfTimer {
    private static final String LOG_TAG = "AIRPerfTimer";
    private TimingLogger m_timer;

    public PerfTimer(String blockName) {
        this.m_timer = null;
        this.m_timer = new TimingLogger(LOG_TAG, blockName);
    }

    public final void newBlock(String blockName) {
        if (AIRLogger.isEnabled()) {
            this.m_timer.addSplit(blockName);
        }
    }

    public final void stop() {
        if (AIRLogger.isEnabled()) {
            this.m_timer.dumpToLog();
        }
    }
}
