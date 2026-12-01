package c.m.x.a.gpg29;

import android.util.Log;
import com.adobe.fre.FREContext;
import java.lang.reflect.Field;
import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Method;
import java.lang.reflect.Proxy;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class a implements t {

    /* JADX INFO: renamed from: c, reason: collision with root package name */
    private static String f0c = "[MMGAPA]";
    FREContext a;
    s b;

    public a(FREContext fREContext) {
        this.a = fREContext;
    }

    @Override // c.m.x.a.gpg29.t
    public final void a(s sVar) {
        this.b = sVar;
        try {
            Field declaredField = this.a.getActivity().getClass().getDeclaredField("sAndroidActivityWrapper");
            declaredField.setAccessible(true);
            Object obj = declaredField.get(null);
            if (obj == null) {
                obj = null;
            }
            if (obj == null) {
                Log.e(f0c, "Could not discover AIR container.");
                return;
            }
            try {
                Class<?>[] declaredClasses = obj.getClass().getDeclaredClasses();
                for (int i = 0; i < declaredClasses.length; i++) {
                    if (declaredClasses[i].getName().contains("ActivityResultCallback")) {
                        Object objNewProxyInstance = Proxy.newProxyInstance(declaredClasses[i].getClassLoader(), new Class[]{declaredClasses[i]}, new b(this, sVar));
                        Method[] methods = obj.getClass().getMethods();
                        for (int i2 = 0; i2 < methods.length; i2++) {
                            if (methods[i2].getName().contains("addActivityResultListener")) {
                                methods[i2].invoke(obj, objNewProxyInstance);
                            }
                        }
                    } else if (declaredClasses[i].getName().contains("StateChangeCallback")) {
                        Object objNewProxyInstance2 = Proxy.newProxyInstance(declaredClasses[i].getClassLoader(), new Class[]{declaredClasses[i]}, new c(this, sVar));
                        Method[] methods2 = obj.getClass().getMethods();
                        for (int i3 = 0; i3 < methods2.length; i3++) {
                            if (methods2[i3].getName().contains("addActivityStateChangeListner")) {
                                methods2[i3].invoke(obj, objNewProxyInstance2);
                            }
                        }
                    }
                }
            } catch (InvocationTargetException e) {
                Log.e(f0c, "Invocation target exception.");
            } catch (Exception e2) {
                Log.e(f0c, "Failed to get the statechange class.");
            }
        } catch (Exception e3) {
            Log.e(f0c, "Exception hooking AIR container.");
            e3.printStackTrace();
        }
    }

    @Override // c.m.x.a.gpg29.t
    public final void a(String str, String str2) {
        this.a.dispatchStatusEventAsync(str, str2);
    }
}
