package com.google.android.gms.internal;

import java.io.IOException;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class zzsx {
    public static final int[] zzbuw = new int[0];
    public static final long[] zzbux = new long[0];
    public static final float[] zzbuy = new float[0];
    public static final double[] zzbuz = new double[0];
    public static final boolean[] zzbuA = new boolean[0];
    public static final String[] zzbuB = new String[0];
    public static final byte[][] zzbuC = new byte[0][];
    public static final byte[] zzbuD = new byte[0];

    static int zzF(int i, int i2) {
        return (i << 3) | i2;
    }

    public static boolean zzb(zzsm zzsmVar, int i) throws IOException {
        return zzsmVar.zzmo(i);
    }

    public static final int zzc(zzsm zzsmVar, int i) throws IOException {
        int i2 = 1;
        int position = zzsmVar.getPosition();
        zzsmVar.zzmo(i);
        while (zzsmVar.zzIX() == i) {
            zzsmVar.zzmo(i);
            i2++;
        }
        zzsmVar.zzms(position);
        return i2;
    }

    static int zzmI(int i) {
        return i & 7;
    }

    public static int zzmJ(int i) {
        return i >>> 3;
    }
}
