package com.google.android.gms.games.internal.game;

import com.google.android.gms.common.api.Releasable;
import com.google.android.gms.common.api.Result;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public interface Acls {

    public interface LoadAclResult extends Releasable, Result {
    }

    public interface LoadFAclResult extends Releasable, Result {
    }

    public interface OnGameplayAclLoadedCallback {
    }

    public interface OnGameplayAclUpdatedCallback {
    }

    public interface OnNotifyAclLoadedCallback {
    }

    public interface OnNotifyAclUpdatedCallback {
    }
}
