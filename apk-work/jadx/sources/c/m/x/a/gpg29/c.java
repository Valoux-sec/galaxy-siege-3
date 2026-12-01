package c.m.x.a.gpg29;

import android.content.res.Configuration;
import java.lang.reflect.InvocationHandler;
import java.lang.reflect.Method;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class c implements InvocationHandler {
    final /* synthetic */ s a;
    final /* synthetic */ a b;

    c(a aVar, s sVar) {
        this.b = aVar;
        this.a = sVar;
    }

    @Override // java.lang.reflect.InvocationHandler
    public final Object invoke(Object obj, Method method, Object[] objArr) {
        String name = method.getName();
        if (name.equals("onActivityStateChanged")) {
            String string = objArr[0].toString();
            if (string.equals("STARTED")) {
                this.a.k();
            } else if (string.equals("RESTARTED")) {
                this.a.l();
            } else if (string.equals("RESUMED")) {
                this.a.m();
            } else if (string.equals("PAUSED")) {
                this.a.n();
            } else if (string.equals("STOPPED")) {
                this.a.o();
            } else if (string.equals("DESTROYED")) {
                this.a.p();
            }
        } else if (name.equals("onConfigurationChanged")) {
            this.a.a((Configuration) objArr[0]);
        } else if (name.equals("equals")) {
            Object obj2 = objArr[0];
            if (obj2 != null && obj2 == this) {
                return true;
            }
            return false;
        }
        return null;
    }
}
