package com.adobe.air;

import java.net.Proxy;
import java.net.ProxySelector;
import java.net.URI;
import java.net.URISyntaxException;
import java.util.List;

/* JADX INFO: loaded from: classes.dex */
public final class AndroidProxySelector {
    private static final int LIST_HEAD = 0;
    private static final String LOG_TAG = "AndroidProxySelector";

    public static String getProxyUrl(String urlToConnect) {
        Proxy proxyUrl;
        try {
            URI serverUri = new URI(urlToConnect);
            ProxySelector defaultProxySelector = ProxySelector.getDefault();
            List<Proxy> proxyServers = defaultProxySelector.select(serverUri);
            if (!proxyServers.isEmpty() && Proxy.NO_PROXY != (proxyUrl = proxyServers.get(0)) && Proxy.Type.HTTP == proxyUrl.type()) {
                return proxyUrl.address().toString();
            }
        } catch (IllegalArgumentException e) {
        } catch (IndexOutOfBoundsException e2) {
        } catch (URISyntaxException e3) {
        }
        return "";
    }
}
