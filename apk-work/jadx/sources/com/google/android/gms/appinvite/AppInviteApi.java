package com.google.android.gms.appinvite;

import android.app.Activity;
import android.support.annotation.NonNull;
import com.google.android.gms.common.api.GoogleApiClient;
import com.google.android.gms.common.api.PendingResult;
import com.google.android.gms.common.api.Status;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public interface AppInviteApi {
    PendingResult<Status> convertInvitation(@NonNull GoogleApiClient googleApiClient, String str);

    PendingResult<AppInviteInvitationResult> getInvitation(@NonNull GoogleApiClient googleApiClient, Activity activity, boolean z);

    @Deprecated
    PendingResult<Status> updateInvitationOnInstall(@NonNull GoogleApiClient googleApiClient, String str);
}
