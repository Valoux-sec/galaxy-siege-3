package com.adobe.air;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class DebuggerSettings {
    private int debuggerPort;
    private String host;
    private boolean listenForConn;

    DebuggerSettings() {
        this.debuggerPort = -1;
        this.host = null;
        this.listenForConn = false;
    }

    DebuggerSettings(int port, String hostOrIP, boolean dolisten) {
        this.debuggerPort = -1;
        this.host = null;
        this.listenForConn = false;
        this.debuggerPort = port;
        this.host = hostOrIP;
        this.listenForConn = dolisten;
    }

    public int getDebuggerPort() {
        return this.debuggerPort;
    }

    public String getHost() {
        return this.host;
    }

    public boolean shouldListen() {
        return this.listenForConn;
    }

    public void setDebugerPort(int port) {
        this.debuggerPort = port;
    }

    public void setHost(String hostOrIP) {
        this.host = hostOrIP;
    }

    public void setListen(boolean listen) {
        this.listenForConn = listen;
    }
}
