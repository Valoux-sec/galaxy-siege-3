package c.m.x.a.iab;

import java.lang.reflect.InvocationHandler;
import java.lang.reflect.Method;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class w implements InvocationHandler {
    final /* synthetic */ y a;
    final /* synthetic */ u b;

    w(u uVar, y yVar) {
        this.b = uVar;
        this.a = yVar;
    }

    @Override // java.lang.reflect.InvocationHandler
    public final Object invoke(Object obj, Method method, Object[] objArr) {
        String name = method.getName();
        if (name.equals("onActivityStateChanged")) {
            String string = objArr[0].toString();
            if (string.equals("STARTED") || string.equals("RESTARTED") || string.equals("RESUMED") || string.equals("PAUSED") || string.equals("STOPPED") || string.equals("DESTROYED")) {
                y yVar = this.a;
            }
        } else if (name.equals("onConfigurationChanged")) {
            y yVar2 = this.a;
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
