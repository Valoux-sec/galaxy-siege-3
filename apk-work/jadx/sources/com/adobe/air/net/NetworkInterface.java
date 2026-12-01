package com.adobe.air.net;

import java.util.Vector;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class NetworkInterface {
    public boolean active = false;
    public String displayName = "";
    public String hardwareAddress = "";
    public int mtu = -1;
    public String name = "";
    public NetworkInterface parent = null;
    public NetworkInterface subInterfaces = null;
    private Vector<InterfaceAddress> addresses = new Vector<>();

    public void addAddress(InterfaceAddress address) {
        this.addresses.add(address);
    }

    public int GetAddressesCount() {
        return this.addresses.size();
    }

    public InterfaceAddress GetAddress(int i) {
        return this.addresses.elementAt(i);
    }
}
