package com.adobe.air;

import android.content.pm.ActivityInfo;
import android.content.pm.PackageManager;
import android.os.Bundle;
import java.io.BufferedInputStream;
import java.io.BufferedOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.ArrayList;
import java.util.Enumeration;
import java.util.HashMap;
import java.util.Iterator;
import java.util.UUID;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;
import java.util.zip.ZipInputStream;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class ApplicationFileManager {
    private static final String APP_PREFIX = "app";
    private static final String APP_XML_PATH = "META-INF/AIR/application.xml";
    private static final String ASSET_STRING = "assets";
    public static String sAndroidPackageName;
    public static String sApkPath;
    public static String sAppDataPath;
    public static String sInitialContentName;
    private final int BUFFER_SIZE = 8192;
    private final int DEFAULT_SIZE = -1;
    private HashMap<Object, Object> mFileInfoMap = new HashMap<>();

    public static void setAndroidPackageName(String packageName) {
        sAndroidPackageName = packageName;
    }

    public static void setAndroidAPKPath(String apkPath) {
        sApkPath = apkPath;
    }

    private static void setAndroidDataPath(String dataPath) {
        sAppDataPath = dataPath;
    }

    public static String getAndroidApkPath() {
        return sApkPath;
    }

    public static String getAndroidAppDataPath() {
        return sAppDataPath;
    }

    public static String getAppXMLRoot() {
        return getAndroidUnzipContentPath() + File.separatorChar + APP_XML_PATH;
    }

    public static String getAppRoot() {
        return getAndroidUnzipContentPath() + File.separatorChar + ASSET_STRING;
    }

    public static String getAndroidUnzipContentPath() {
        return sAppDataPath;
    }

    private File getApkPathFile() {
        String apkPath = getAndroidApkPath();
        File apkPathFile = new File(apkPath);
        return apkPathFile;
    }

    private static void setInitialContentName(String name) {
        sInitialContentName = name;
    }

    ApplicationFileManager() {
        procZipContents(getApkPathFile());
    }

    public static boolean deleteUnzippedContents(String filePath) {
        File fileObj = new File(filePath);
        if (fileObj.isDirectory()) {
            File[] aFiles = fileObj.listFiles();
            for (File file : aFiles) {
                deleteUnzippedContents(file.getAbsolutePath());
            }
        }
        return fileObj.delete();
    }

    public void deleteFile(String filePath) {
        File fileObj = new File(filePath);
        fileObj.delete();
    }

    public void procZipContents(File apkPath) {
        try {
            ZipFile zip = new ZipFile(apkPath);
            Enumeration<? extends ZipEntry> enumEntry = zip.entries();
            while (enumEntry.hasMoreElements()) {
                ZipEntry entry = enumEntry.nextElement();
                String assetName = entry.getName();
                if (assetName.substring(0, ASSET_STRING.length()).equals(ASSET_STRING)) {
                    FileInfo fileInfo = new FileInfo(entry.getSize(), true, false);
                    this.mFileInfoMap.put(assetName, fileInfo);
                    File assetFile = new File(assetName);
                    for (File assetFile2 = assetFile; assetFile2.getParent() != null; assetFile2 = new File(assetFile2.getParent())) {
                        FileInfo parentFileInfo = (FileInfo) this.mFileInfoMap.get(assetFile2.getParent());
                        if (parentFileInfo != null) {
                            break;
                        }
                        FileInfo parentFileInfo2 = new FileInfo(-1L, false, true);
                        this.mFileInfoMap.put(assetFile2.getParent(), parentFileInfo2);
                    }
                }
            }
            zip.close();
        } catch (Exception e) {
        }
    }

    public boolean fileExists(String assetPath) {
        String fPath = !assetPath.equals("") ? ASSET_STRING + File.separator + assetPath : ASSET_STRING;
        return this.mFileInfoMap.containsKey(fPath);
    }

    public boolean isDirectory(String assetPath) {
        String fPath = !assetPath.equals("") ? ASSET_STRING + File.separator + assetPath : ASSET_STRING;
        FileInfo fileInfo = (FileInfo) this.mFileInfoMap.get(fPath);
        return fileInfo != null && fileInfo.mIsDirectory;
    }

    public long getLSize(String assetPath) {
        String fPath = ASSET_STRING + File.separator + assetPath;
        FileInfo fileInfo = (FileInfo) this.mFileInfoMap.get(fPath);
        if (fileInfo == null || fileInfo.mFileSize == -1) {
            return 0L;
        }
        return fileInfo.mFileSize;
    }

    public boolean addToCache(String filepath) {
        return (sInitialContentName == null || filepath.indexOf(sInitialContentName) == -1) ? false : true;
    }

    public boolean readFileName(String assetPath) throws Throwable {
        String fPath = ASSET_STRING + File.separator + assetPath;
        String fullDirPath = getAndroidUnzipContentPath() + File.separatorChar;
        File actualFile = new File(fullDirPath + fPath);
        if (actualFile.exists()) {
            return true;
        }
        File apkPath = getApkPathFile();
        ZipFile zip = null;
        try {
            ZipFile zip2 = new ZipFile(apkPath);
            try {
                Enumeration<? extends ZipEntry> enumEntry = zip2.entries();
                while (enumEntry.hasMoreElements()) {
                    ZipEntry entry = enumEntry.nextElement();
                    String assetName = entry.getName();
                    if (assetName.substring(0, ASSET_STRING.length()).equals(ASSET_STRING)) {
                        if (assetName.equals(fPath)) {
                            InputStream in = zip2.getInputStream(entry);
                            File parentFolderHierarchy = new File(actualFile.getParent());
                            parentFolderHierarchy.mkdirs();
                            BufferedOutputStream out = new BufferedOutputStream(new FileOutputStream(actualFile), 8192);
                            try {
                                byte[] data = new byte[8192];
                                while (true) {
                                    int readBytes = in.read(data);
                                    if (readBytes == -1) {
                                        break;
                                    }
                                    out.write(data, 0, readBytes);
                                }
                                closeInputStream(in);
                                closeOutputStream(out);
                                break;
                            } catch (Exception e) {
                                zip = zip2;
                                if (zip != null) {
                                    try {
                                        zip.close();
                                    } catch (Exception e2) {
                                    }
                                }
                            } catch (Throwable th) {
                                th = th;
                                zip = zip2;
                                if (zip != null) {
                                    try {
                                        zip.close();
                                    } catch (Exception e3) {
                                    }
                                }
                                throw th;
                            }
                        } else if (assetName.startsWith(fPath + "/")) {
                            File folderHierarchy = new File(fullDirPath + fPath);
                            folderHierarchy.mkdirs();
                            break;
                        }
                    }
                }
                if (zip2 != null) {
                    try {
                        zip2.close();
                    } catch (Exception e4) {
                    }
                }
            } catch (Exception e5) {
                zip = zip2;
            } catch (Throwable th2) {
                th = th2;
                zip = zip2;
            }
        } catch (Exception e6) {
        } catch (Throwable th3) {
            th = th3;
        }
        return true;
    }

    public void copyFolder(String assetPath) {
        BufferedOutputStream out;
        String fPath = !assetPath.equals("") ? ASSET_STRING + File.separator + assetPath : ASSET_STRING;
        String fullDirPath = getAndroidUnzipContentPath() + File.separatorChar;
        File apkPath = getApkPathFile();
        try {
            ZipInputStream in = new ZipInputStream(new BufferedInputStream(new FileInputStream(apkPath), 8192));
            BufferedOutputStream out2 = null;
            while (true) {
                try {
                    ZipEntry entry = in.getNextEntry();
                    if (entry != null) {
                        String assetName = entry.getName();
                        if (assetName.substring(0, ASSET_STRING.length()).equals(ASSET_STRING)) {
                            if (assetName.startsWith(fPath)) {
                                File actualFile = new File(fullDirPath + assetName);
                                File parentFolderHierarchy = new File(actualFile.getParent());
                                parentFolderHierarchy.mkdirs();
                                out = new BufferedOutputStream(new FileOutputStream(actualFile), 8192);
                                byte[] data = new byte[8192];
                                while (true) {
                                    int readBytes = in.read(data, 0, 8192);
                                    if (readBytes == -1) {
                                        break;
                                    } else {
                                        out.write(data, 0, readBytes);
                                    }
                                }
                                closeOutputStream(out);
                            } else {
                                out = out2;
                            }
                            out2 = out;
                        }
                    } else {
                        closeInputStream(in);
                        return;
                    }
                } catch (Exception e) {
                    return;
                }
            }
        } catch (Exception e2) {
        }
    }

    public String[] appDirectoryNameList(String assetPath) {
        String assetName = !assetPath.equals("") ? ASSET_STRING + File.separator + assetPath : ASSET_STRING;
        Iterator<Object> it = this.mFileInfoMap.keySet().iterator();
        ArrayList<String> nameList = new ArrayList<>();
        while (it.hasNext()) {
            String key = (String) it.next();
            if (!key.equals(assetName) && key.startsWith(assetName) && -1 == key.indexOf(File.separator, assetName.length() + 1)) {
                String filename = key.substring(assetName.length() + 1);
                nameList.add(filename);
            }
        }
        return (String[]) nameList.toArray(new String[0]);
    }

    public boolean[] appDirectoryTypeList(String assetPath) {
        String assetName = !assetPath.equals("") ? ASSET_STRING + File.separator + assetPath : ASSET_STRING;
        Iterator<Object> it = this.mFileInfoMap.keySet().iterator();
        ArrayList<Boolean> typeList = new ArrayList<>();
        while (it.hasNext()) {
            String key = (String) it.next();
            if (!key.equals(assetName) && key.startsWith(assetName) && -1 == key.indexOf(File.separator, assetName.length() + 1)) {
                FileInfo fileInfo = (FileInfo) this.mFileInfoMap.get(key);
                Boolean isFile = new Boolean(fileInfo.mIsFile);
                typeList.add(isFile);
            }
        }
        boolean[] list = new boolean[typeList.size()];
        for (int i = 0; i < list.length; i++) {
            list[i] = typeList.get(i).booleanValue();
        }
        return list;
    }

    private static void RefreshAppCache(String appcachepath, String id) {
        File cachedir = new File(appcachepath + File.separator + id);
        if (!cachedir.exists()) {
            deleteDir(new File(appcachepath));
        }
    }

    public static boolean deleteDir(File file) {
        if (file.isDirectory()) {
            File[] children = file.listFiles();
            for (File child : children) {
                if (!deleteDir(child)) {
                    return false;
                }
            }
        }
        return file.delete();
    }

    public static void processAndroidDataPath(String cacheDirPath) {
        String uniqueVersionID = APP_PREFIX;
        String appCacheDir = cacheDirPath + File.separator + APP_PREFIX;
        String initialContentName = null;
        try {
            ActivityInfo actInfo = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity().getPackageManager().getActivityInfo(AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity().getComponentName(), 128);
            Bundle bundle = actInfo.metaData;
            if (bundle != null) {
                uniqueVersionID = (String) bundle.get("uniqueappversionid");
                if (AndroidActivityWrapper.IsGamePreviewMode()) {
                    uniqueVersionID = UUID.randomUUID().toString();
                }
                RefreshAppCache(appCacheDir, uniqueVersionID);
                initialContentName = (String) bundle.get("initialcontent");
            }
        } catch (PackageManager.NameNotFoundException e) {
        } catch (NullPointerException e2) {
        }
        setAndroidDataPath(appCacheDir + File.separator + uniqueVersionID);
        File appPath = new File(appCacheDir + File.separator + uniqueVersionID);
        appPath.mkdirs();
        setInitialContentName(initialContentName);
    }

    private void closeInputStream(InputStream in) throws Exception {
        in.close();
    }

    private void closeOutputStream(OutputStream out) throws Exception {
        out.flush();
        out.close();
    }

    public static void checkAndCreateAppDataDir() {
        File applicationDir = new File(sAppDataPath);
        if (!applicationDir.exists()) {
            try {
                applicationDir.mkdirs();
            } catch (SecurityException e) {
            }
        }
    }
}
