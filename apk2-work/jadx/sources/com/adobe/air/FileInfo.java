package com.adobe.air;

/* JADX INFO: compiled from: ApplicationFileManager.java */
/* JADX INFO: loaded from: classes.dex */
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
