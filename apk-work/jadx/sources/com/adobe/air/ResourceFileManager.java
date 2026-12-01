package com.adobe.air;

import android.content.Context;
import android.content.res.AssetFileDescriptor;
import android.content.res.Resources;
import android.net.Uri;
import com.adobe.air.utils.Utils;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.IOException;
import java.io.InputStream;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class ResourceFileManager {
    private final Context mAppContext;
    private final Resources mAppResources;
    private ResourceIdMap mResourceIdMap;

    ResourceFileManager(Context appContext) {
        this.mResourceIdMap = null;
        this.mAppContext = appContext;
        this.mAppResources = appContext.getResources();
        try {
            ClassLoader cl = this.mAppContext.getClassLoader();
            Class<?> resourceClass = cl.loadClass(this.mAppContext.getPackageName() + ".R");
            this.mResourceIdMap = new ResourceIdMap(resourceClass);
        } catch (ClassNotFoundException e) {
        }
    }

    public InputStream getFileStreamFromRawRes(int resId) throws Resources.NotFoundException {
        InputStream stream = this.mAppResources.openRawResource(resId);
        if (stream == null) {
        }
        return stream;
    }

    public String readFileFromRawRes(int resId) {
        String retString = new String();
        try {
            InputStream in = getFileStreamFromRawRes(resId);
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            Utils.writeThrough(in, out);
            String retString2 = new String(out.toByteArray(), "UTF-8");
            return retString2;
        } catch (Exception e) {
            return retString;
        }
    }

    public InputStream getStream(int resId) throws Resources.NotFoundException {
        InputStream in = this.mAppResources.openRawResource(resId);
        return in;
    }

    public void extractResource(int resId, File path) throws IOException {
        InputStream in = getStream(resId);
        Utils.writeOut(in, path);
        in.close();
    }

    public boolean resExists(int resId) {
        if (resId <= 0) {
            return false;
        }
        try {
            InputStream in = this.mAppResources.openRawResource(resId);
            return in != null;
        } catch (Exception e) {
            return false;
        }
    }

    public int lookupResId(String resIdString) {
        try {
            if (this.mResourceIdMap != null) {
                return this.mResourceIdMap.getId(resIdString);
            }
        } catch (Resources.NotFoundException e) {
        }
        return -1;
    }

    private String remapSpecialFileNames(String resName) {
        if (resName.equals("ss.cfg") || resName.equals("ss.sgn") || resName.equals("mms.cfg")) {
            return resName.replace('.', '_');
        }
        return null;
    }

    private boolean resExists(String resName) {
        String remappedResName = remapSpecialFileNames(resName);
        if (remappedResName == null) {
            return false;
        }
        boolean retVal = resExists(lookupResId("raw." + remappedResName));
        return retVal;
    }

    public AssetFileDescriptor GetAssetFileDescriptor(String resName) {
        try {
            String resIdString = remapSpecialFileNames(resName);
            String suffix = resIdString != null ? resIdString : resName;
            Uri uri = Uri.parse("android.resource://" + this.mAppContext.getPackageName() + "/raw/" + suffix);
            AssetFileDescriptor resFileDes = this.mAppContext.getContentResolver().openAssetFileDescriptor(uri, "r");
            return resFileDes;
        } catch (Exception e) {
            return null;
        }
    }

    public String getResourceName(int id) {
        try {
            return this.mAppResources.getResourceName(id);
        } catch (Exception e) {
            return "null";
        }
    }

    public String getResourceEntryName(int id) {
        try {
            return this.mAppResources.getResourceEntryName(id);
        } catch (Exception e) {
            return "null";
        }
    }
}
