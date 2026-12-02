package com.adobe.air;

import android.net.Uri;
import java.io.BufferedInputStream;
import java.io.FileNotFoundException;
import java.io.IOException;
import java.io.InputStream;

/* JADX INFO: loaded from: classes.dex */
public class AndroidMediaStream {
    private static final int ERROR = -2;
    private BufferedInputStream mBufferedStream = null;
    private int mBufferSize = 0;
    private Uri mContentURI = null;

    public boolean loadContentURI(String URI) {
        this.mContentURI = Uri.parse(URI);
        if (this.mBufferedStream == null) {
            AndroidActivityWrapper act = AndroidActivityWrapper.GetAndroidActivityWrapper();
            try {
                InputStream is = act.getActivity().getContentResolver().openInputStream(this.mContentURI);
                this.mBufferedStream = new BufferedInputStream(is);
            } catch (FileNotFoundException e) {
                return false;
            } catch (Exception e2) {
                return false;
            }
        }
        return true;
    }

    public int Read(byte[] buffer, int count) {
        try {
            int readBytes = this.mBufferedStream.read(buffer, 0, count);
            return readBytes;
        } catch (IOException e) {
            return -2;
        }
    }

    public void Close() {
        if (this.mBufferedStream != null) {
            try {
                this.mBufferedStream.close();
            } catch (Exception e) {
            }
            this.mBufferedStream = null;
        }
    }
}
