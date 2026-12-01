package c.m.x.a.iab;

import android.content.ComponentName;
import android.content.ServiceConnection;
import android.os.IBinder;
import android.os.RemoteException;
import com.android.vending.billing.IInAppBillingService;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class e implements ServiceConnection {
    final /* synthetic */ n a;
    final /* synthetic */ d b;

    e(d dVar, n nVar) {
        this.b = dVar;
        this.a = nVar;
    }

    @Override // android.content.ServiceConnection
    public final void onServiceConnected(ComponentName componentName, IBinder iBinder) {
        this.b.c("Billing service connected.");
        this.b.h = IInAppBillingService.Stub.a(iBinder);
        String packageName = this.b.g.getPackageName();
        try {
            this.b.c("Checking for in-app billing 3 support.");
            int iA = this.b.h.a(3, packageName, "inapp");
            if (iA != 0) {
                if (this.a != null) {
                    this.a.a(new p(iA, "Error checking for billing v3 support."));
                }
                this.b.d = false;
                return;
            }
            this.b.c("In-app billing version 3 supported for " + packageName);
            int iA2 = this.b.h.a(3, packageName, "subs");
            if (iA2 == 0) {
                this.b.c("Subscriptions AVAILABLE.");
                this.b.d = true;
            } else {
                this.b.c("Subscriptions NOT AVAILABLE. Response: " + iA2);
            }
            this.b.f9c = true;
            if (this.a != null) {
                this.a.a(new p(0, "Setup successful."));
            }
        } catch (RemoteException e) {
            if (this.a != null) {
                this.a.a(new p(-1001, "RemoteException while setting up in-app billing."));
            }
            e.printStackTrace();
        }
    }

    @Override // android.content.ServiceConnection
    public final void onServiceDisconnected(ComponentName componentName) {
        this.b.c("Billing service disconnected.");
        this.b.h = null;
    }
}
