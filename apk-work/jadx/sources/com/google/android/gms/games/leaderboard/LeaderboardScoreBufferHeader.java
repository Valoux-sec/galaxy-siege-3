package com.google.android.gms.games.leaderboard;

import android.os.Bundle;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class LeaderboardScoreBufferHeader {
    private final Bundle zzUH;

    public static final class Builder {
        private Builder() {
        }
    }

    public LeaderboardScoreBufferHeader(Bundle bundle) {
        this.zzUH = bundle == null ? new Bundle() : bundle;
    }

    public Bundle asBundle() {
        return this.zzUH;
    }
}
