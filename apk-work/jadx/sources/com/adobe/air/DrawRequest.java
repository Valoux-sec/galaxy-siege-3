package com.adobe.air;

import android.graphics.Bitmap;

/* JADX INFO: compiled from: AIRWindowThreadedSurfaceView.java */
/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
class DrawRequest {
    public static final int messageID = 1009;
    public int bgColor;
    public Bitmap bm;
    public int dstHt;
    public int dstWd;
    public int dstX;
    public int dstY;
    public boolean fullsc;
    public int ht;
    public boolean scale;
    public int wd;
    public int x;
    public int y;

    public DrawRequest(int _x, int _y, int _wd, int _ht, Bitmap _bm) {
        this.scale = false;
        this.fullsc = false;
        this.x = _x;
        this.y = _y;
        this.wd = _wd;
        this.ht = _ht;
        this.bm = _bm;
        this.scale = false;
    }

    public DrawRequest(int _x, int _y, int _wd, int _ht, Bitmap _bm, int _dstX, int _dstY, int _dstWd, int _dstHt, boolean _fullsc, int _bgColor) {
        this.scale = false;
        this.fullsc = false;
        this.x = _x;
        this.y = _y;
        this.wd = _wd;
        this.ht = _ht;
        this.bm = _bm;
        this.dstX = _dstX;
        this.dstY = _dstY;
        this.dstWd = _dstWd;
        this.dstHt = _dstHt;
        this.scale = true;
        this.fullsc = _fullsc;
        this.bgColor = _bgColor;
    }
}
