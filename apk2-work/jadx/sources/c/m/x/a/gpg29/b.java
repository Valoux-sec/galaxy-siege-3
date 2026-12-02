package c.m.x.a.gpg29;

import java.lang.reflect.InvocationHandler;
import java.lang.reflect.Method;

/* JADX INFO: loaded from: classes.dex */
final class b implements InvocationHandler {
    final /* synthetic */ s a;
    final /* synthetic */ a b;

    b(a aVar, s sVar) {
        this.b = aVar;
        this.a = sVar;
    }

    @Override // java.lang.reflect.InvocationHandler
    public final Object invoke(Object obj, Method method, Object[] objArr) {
        String name = method.getName();
        if (name.equals("onActivityResult")) {
            this.a.a(((Integer) objArr[0]).intValue(), ((Integer) objArr[1]).intValue());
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
