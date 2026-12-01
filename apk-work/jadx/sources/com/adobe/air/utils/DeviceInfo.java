package com.adobe.air.utils;

import java.io.IOException;
import java.io.InputStream;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class DeviceInfo {
    static String getHardwareInfo() {
        String s;
        int i;
        int i2;
        try {
            String[] args = {"/system/bin/cat", "/proc/cpuinfo"};
            ProcessBuilder cmd = new ProcessBuilder(args);
            byte[] buf = new byte[1024];
            Process proc = cmd.start();
            InputStream is = proc.getInputStream();
            int i3 = is.read(buf, 0, 1024);
            if (i3 >= 0 && (i = (s = new String(buf, 0, i3)).indexOf("Hardware")) >= 0 && (i2 = s.indexOf(58, i)) >= 0) {
                return s.substring(i2 + 1, s.indexOf(10, i2 + 1)).trim();
            }
            is.close();
            return new String("");
        } catch (IOException e) {
        }
    }

    static String getTotalMemory() {
        String s;
        int i;
        int i2;
        try {
            String[] args = {"/system/bin/cat", "/proc/meminfo"};
            ProcessBuilder cmd = new ProcessBuilder(args);
            byte[] buf = new byte[1024];
            Process proc = cmd.start();
            InputStream is = proc.getInputStream();
            int i3 = is.read(buf, 0, 1024);
            if (i3 >= 0 && (i = (s = new String(buf, 0, i3)).indexOf("MemTotal")) >= 0 && (i2 = s.indexOf(58, i)) >= 0) {
                return s.substring(i2 + 1, s.indexOf(10, i2 + 1)).trim();
            }
            is.close();
            return new String("");
        } catch (IOException e) {
        }
    }

    static String getCPUCount() {
        try {
            String[] args = {"/system/bin/cat", "/sys/devices/system/cpu/present"};
            ProcessBuilder cmd = new ProcessBuilder(args);
            byte[] buf = new byte[1024];
            Process proc = cmd.start();
            InputStream is = proc.getInputStream();
            int i = is.read(buf, 0, 1024);
            if (i >= 0) {
                String s = new String(buf, 0, i);
                int i2 = s.indexOf("-");
                if (i2 >= 0) {
                    String strTempResult = s.substring(i2 + 1, i2 + 2);
                    int intResult = Integer.parseInt(strTempResult);
                    return Integer.toString(intResult + 1);
                }
                String strTempResult2 = s.substring(0, 1);
                int intResult2 = Integer.parseInt(strTempResult2);
                return Integer.toString(intResult2 + 1);
            }
            is.close();
            return new String("");
        } catch (IOException e) {
        }
    }
}
