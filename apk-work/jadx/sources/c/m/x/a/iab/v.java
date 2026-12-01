package c.m.x.a.iab;

import android.content.Intent;
import java.lang.reflect.InvocationHandler;
import java.lang.reflect.Method;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
final class v implements InvocationHandler {
    final /* synthetic */ y a;
    final /* synthetic */ u b;

    v(u uVar, y yVar) {
        this.b = uVar;
        this.a = yVar;
    }

    @Override // java.lang.reflect.InvocationHandler
    public final Object invoke(Object obj, Method method, Object[] objArr) {
        String name = method.getName();
        if (name.equals("onActivityResult")) {
            this.a.a(((Integer) objArr[0]).intValue(), ((Integer) objArr[1]).intValue(), (Intent) objArr[2]);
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
