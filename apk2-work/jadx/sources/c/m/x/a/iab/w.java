package c.m.x.a.iab;

import java.lang.reflect.InvocationHandler;
import java.lang.reflect.Method;

/* JADX INFO: loaded from: classes.dex */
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
