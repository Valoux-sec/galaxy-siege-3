package com.adobe.air;

/* JADX INFO: compiled from: ApplicationFileManager.java */
/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
class FileInfo {
    public long mFileSize;
    public boolean mIsDirectory;
    public boolean mIsFile;

    FileInfo(long fileSize, boolean isFile, boolean isDirectory) {
        this.mFileSize = fileSize;
        this.mIsFile = isFile;
        this.mIsDirectory = isDirectory;
    }
}
