package com.google.android.gms.games.internal.events;

import java.util.concurrent.atomic.AtomicReference;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public abstract class EventIncrementManager {
    private final AtomicReference<EventIncrementCache> zzaIj = new AtomicReference<>();

    public void flush() {
        EventIncrementCache eventIncrementCache = this.zzaIj.get();
        if (eventIncrementCache != null) {
            eventIncrementCache.flush();
        }
    }

    public void zzp(String str, int i) {
        EventIncrementCache eventIncrementCacheZzwS = this.zzaIj.get();
        if (eventIncrementCacheZzwS == null) {
            eventIncrementCacheZzwS = zzwS();
            if (!this.zzaIj.compareAndSet(null, eventIncrementCacheZzwS)) {
                eventIncrementCacheZzwS = this.zzaIj.get();
            }
        }
        eventIncrementCacheZzwS.zzw(str, i);
    }

    protected abstract EventIncrementCache zzwS();
}
