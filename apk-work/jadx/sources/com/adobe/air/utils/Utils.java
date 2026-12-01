package com.adobe.air.utils;

import android.content.Context;
import android.content.SharedPreferences;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.content.res.Resources;
import android.net.ConnectivityManager;
import android.net.NetworkInfo;
import android.os.Environment;
import android.os.Process;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import com.adobe.air.AndroidActivityWrapper;
import com.adobe.air.BuildConfig;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileNotFoundException;
import java.io.FileOutputStream;
import java.io.FileWriter;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.lang.reflect.Field;
import java.util.HashMap;
import java.util.Scanner;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class Utils {
    private static String sRuntimePackageName;

    public static native boolean nativeConnectDebuggerSocket(String str);

    public static String getRuntimePackageName() {
        return sRuntimePackageName;
    }

    public static void setRuntimePackageName(String runtimePackageName) {
        sRuntimePackageName = runtimePackageName;
    }

    public static boolean hasCaptiveRuntime() {
        return !BuildConfig.APPLICATION_ID.equals(sRuntimePackageName);
    }

    static void KillProcess() {
        Process.killProcess(Process.myPid());
    }

    public static boolean writeStringToFile(String value, String filePath) {
        File debuggerInfo = new File(filePath);
        if (!debuggerInfo.exists()) {
            try {
                debuggerInfo.createNewFile();
            } catch (IOException e) {
                return false;
            }
        }
        byte[] data = value.getBytes();
        try {
            OutputStream pOut = new FileOutputStream(debuggerInfo);
            pOut.write(data, 0, data.length);
            pOut.close();
            return true;
        } catch (IOException e2) {
            return false;
        }
    }

    public static void writeOut(InputStream in, File f) throws IOException {
        OutputStream out = new FileOutputStream(f);
        writeThrough(in, out);
        out.close();
    }

    public static void writeThrough(InputStream in, OutputStream out) throws IOException {
        byte[] buffer = new byte[4096];
        while (true) {
            int len = in.read(buffer);
            if (len != -1) {
                if (out != null) {
                    out.write(buffer, 0, len);
                    out.flush();
                }
            } else {
                return;
            }
        }
    }

    public static void copyTo(File source, File dest) throws IOException {
        if (source.isDirectory()) {
            dest.mkdirs();
            for (File sourceChild : source.listFiles()) {
                File destChild = new File(dest, sourceChild.getName());
                copyTo(sourceChild, destChild);
            }
            return;
        }
        InputStream in = new FileInputStream(source);
        OutputStream out = new FileOutputStream(dest);
        copyTo(in, out);
        in.close();
        out.close();
    }

    public static void copyTo(InputStream in, OutputStream out) throws IOException {
        byte[] buffer = new byte[1024];
        while (true) {
            int read = in.read(buffer);
            if (read > 0) {
                out.write(buffer, 0, read);
            } else {
                return;
            }
        }
    }

    public static void writeBufferToFile(StringBuffer out, File path) throws IOException {
        FileWriter buf = new FileWriter(path);
        buf.write(out.toString());
        buf.close();
    }

    public static HashMap<String, String> parseKeyValuePairFile(File path, String delim) throws IllegalStateException, FileNotFoundException {
        return parseKeyValuePairFile(new FileInputStream(path), delim);
    }

    public static HashMap<String, String> parseKeyValuePairFile(InputStream stream, String delim) throws IllegalStateException {
        HashMap<String, String> keyValue = new HashMap<>();
        Scanner scanner = new Scanner(stream);
        while (scanner.hasNextLine()) {
            Scanner lineScanner = new Scanner(scanner.nextLine());
            lineScanner.useDelimiter(delim);
            if (lineScanner.hasNext()) {
                String name = lineScanner.next();
                String value = lineScanner.next();
                keyValue.put(name.trim(), value.trim());
            }
            lineScanner.close();
        }
        scanner.close();
        return keyValue;
    }

    public static void writeStringToFile(String content, File path) throws IOException {
        FileWriter out = new FileWriter(path);
        out.write(content);
        out.close();
    }

    public static String ReplaceTextContentWithStars(String text) {
        int length = text.length();
        char[] val = new char[length];
        for (int i = 0; i < length; i++) {
            val[i] = '*';
        }
        String text2 = new String(val);
        return text2;
    }

    public static String GetResourceStringFromRuntime(String name, Resources resources) {
        int resourceId = resources.getIdentifier(name, "string", sRuntimePackageName);
        return resources.getString(resourceId);
    }

    public static View GetWidgetInViewByName(String name, Resources resources, View view) {
        int resourceId = resources.getIdentifier(name, "id", sRuntimePackageName);
        return view.findViewById(resourceId);
    }

    public static View GetLayoutViewFromRuntime(String type, Resources resources, LayoutInflater inf) {
        int resourceId = resources.getIdentifier(type, "layout", sRuntimePackageName);
        if (resourceId != 0) {
            return inf.inflate(resourceId, (ViewGroup) null);
        }
        return null;
    }

    public static View GetLayoutView(String type, Resources resources, LayoutInflater inf) {
        String packageName = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity().getPackageName();
        int resourceId = resources.getIdentifier(type, "layout", packageName);
        if (resourceId != 0) {
            return inf.inflate(resourceId, (ViewGroup) null);
        }
        return null;
    }

    public static View GetWidgetInViewByNameFromPackage(String name, Resources resources, View view) {
        String packageName = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity().getPackageName();
        int resourceId = resources.getIdentifier(name, "id", packageName);
        return view.findViewById(resourceId);
    }

    public static View GetWidgetInView(String name, Resources resources, View view) {
        String packageName = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity().getPackageName();
        int resourceId = resources.getIdentifier(name, "id", packageName);
        return view.findViewById(resourceId);
    }

    public static String GetResourceString(String name, Resources resources) {
        String packageName = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity().getPackageName();
        int resourceId = resources.getIdentifier(name, "string", packageName);
        return resources.getString(resourceId);
    }

    public static String GetExternalStorageDirectory() {
        return Environment.getExternalStorageDirectory().getAbsolutePath();
    }

    public static String GetSharedDataDirectory() {
        return Environment.getDataDirectory().getAbsolutePath();
    }

    public static String GetLibCorePath(Context context) {
        return GetNativeLibraryPath(context, "libCore.so");
    }

    public static String GetLibSTLPath(Context context) {
        return GetNativeLibraryPath(context, "libc++_shared.so");
    }

    public static String GetNativeLibraryPath(Context context, String name) {
        String nativeLibraryPath = null;
        try {
            PackageManager pkg = context.getPackageManager();
            ApplicationInfo info = pkg.getApplicationInfo(sRuntimePackageName, 0);
            Field nativeLibDirField = ApplicationInfo.class.getField("nativeLibraryDir");
            Field codePath = ApplicationInfo.class.getField("sourceDir");
            if (nativeLibDirField != null) {
                String sourceDir = (String) codePath.get(info);
                if (sourceDir.startsWith("/system/app/")) {
                    nativeLibraryPath = new String("/system/lib/" + sRuntimePackageName + "/" + name);
                } else {
                    String dir = (String) nativeLibDirField.get(info);
                    nativeLibraryPath = dir.concat("/" + name);
                }
            }
        } catch (Exception e) {
        }
        if (nativeLibraryPath == null) {
            return new String("/data/data/" + sRuntimePackageName + "/lib/" + name);
        }
        return nativeLibraryPath;
    }

    public static String GetNativeExtensionPath(Context context, String name) {
        String nativeExtensionPath = null;
        try {
            PackageManager pkg = context.getPackageManager();
            ApplicationInfo info = pkg.getApplicationInfo(sRuntimePackageName, 0);
            Field nativeLibDirField = ApplicationInfo.class.getField("nativeLibraryDir");
            Field codePath = ApplicationInfo.class.getField("sourceDir");
            String nativePath = info.nativeLibraryDir;
            File aneLib = null;
            try {
                File aneLib2 = new File(nativePath, name);
                aneLib = aneLib2;
            } catch (Exception e) {
            }
            if (aneLib != null && aneLib.exists()) {
                return aneLib.getAbsolutePath();
            }
            if (nativeLibDirField != null) {
                String sourceDir = (String) codePath.get(info);
                nativeExtensionPath = sourceDir.startsWith("/system/app/") ? new String("/system/lib/" + sRuntimePackageName + "/" + name) : new String("/data/data/" + context.getPackageName() + "/lib/" + name);
            }
            if (nativeExtensionPath == null) {
                nativeExtensionPath = new String("/data/data/" + sRuntimePackageName + "/lib/" + name);
            }
            return nativeExtensionPath;
        } catch (Exception e2) {
        }
    }

    /* JADX WARN: Code duplicated, block: B:20:0x0049 A[Catch: Exception -> 0x004d, TRY_LEAVE, TryCatch #1 {Exception -> 0x004d, blocks: (B:18:0x0044, B:20:0x0049), top: B:40:0x0044 }] */
    /* JADX WARN: Code duplicated, block: B:28:0x0057 A[Catch: Exception -> 0x005d, TRY_LEAVE, TryCatch #2 {Exception -> 0x005d, blocks: (B:26:0x0052, B:28:0x0057), top: B:42:0x0052 }] */
    public static String GetTelemetrySettings(Context context, String telemetryFileName, String monocleCompanionAppId) throws Throwable {
        String settings = null;
        ByteArrayOutputStream sos = null;
        InputStream stream = null;
        try {
            stream = context.getResources().getAssets().open(telemetryFileName, 1);
            ByteArrayOutputStream sos2 = new ByteArrayOutputStream();
            try {
                copyTo(stream, sos2);
                settings = sos2.toString();
                if (stream != null) {
                    try {
                        stream.close();
                    } catch (Exception e) {
                    }
                }
                if (sos2 != null) {
                    sos2.close();
                }
            } catch (Exception e2) {
                sos = sos2;
                if (stream != null) {
                    try {
                        stream.close();
                        if (sos != null) {
                            sos.close();
                        }
                    } catch (Exception e3) {
                    }
                } else if (sos != null) {
                    sos.close();
                }
            } catch (Throwable th) {
                th = th;
                sos = sos2;
                if (stream != null) {
                    try {
                        stream.close();
                        if (sos != null) {
                            sos.close();
                        }
                    } catch (Exception e4) {
                        throw th;
                    }
                } else if (sos != null) {
                    sos.close();
                }
                throw th;
            }
        } catch (Exception e5) {
        } catch (Throwable th2) {
            th = th2;
        }
        if (settings == null) {
            try {
                Context monocleContext = context.createPackageContext(monocleCompanionAppId, 0);
                SharedPreferences pref = monocleContext.getSharedPreferences("telemetry", 1);
                return pref.getString("content", "");
            } catch (Exception e6) {
                return settings;
            }
        }
        return settings;
    }

    public static boolean isNetworkAvailable(Context ctx) {
        ConnectivityManager cm = (ConnectivityManager) ctx.getSystemService("connectivity");
        NetworkInfo networkInfo = cm.getActiveNetworkInfo();
        if (networkInfo == null || !networkInfo.isConnected()) {
            return false;
        }
        return true;
    }
}
