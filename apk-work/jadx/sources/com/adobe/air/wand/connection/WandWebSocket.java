package com.adobe.air.wand.connection;

import android.app.Activity;
import android.net.ConnectivityManager;
import android.net.wifi.WifiInfo;
import android.net.wifi.WifiManager;
import android.os.AsyncTask;
import com.adobe.air.wand.Version;
import com.google.android.gms.location.places.Place;
import java.io.IOException;
import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Method;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.NetworkInterface;
import java.net.SocketException;
import java.net.URL;
import java.net.URLEncoder;
import java.net.UnknownHostException;
import java.nio.channels.CancelledKeyException;
import java.util.Enumeration;
import java.util.Timer;
import java.util.TimerTask;
import java.util.regex.Pattern;
import org.apache.http.client.HttpClient;
import org.apache.http.client.methods.HttpGet;
import org.apache.http.client.methods.HttpUriRequest;
import org.apache.http.conn.util.InetAddressUtils;
import org.apache.http.impl.client.DefaultHttpClient;
import org.java_websocket.WebSocket;
import org.java_websocket.handshake.ClientHandshake;
import org.java_websocket.server.WebSocketServer;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class WandWebSocket implements Connection {
    private static final String CONNECT_PING_URL = "http://dh8vjmvwgc27o.cloudfront.net/AIRGamepad/connect_ping.txt";
    private static final String LOG_TAG = "WandWebSocket";
    private static final String WEBSOCKET_PROTOCOL = "WEBSOCKET";
    private Activity mActivity;
    private Timer mHandshakeTimer;
    private final String OPEN_SYNCHRONIZER = "OPEN_SYNCHRONIZER";
    private final String HANDSHAKE_SYNCHRONIZER = "HANDSHAKE_SYNCHRONIZER";
    private Connection.Listener mConnectionListener = null;
    private WebSocket mConnection = null;
    private boolean mAllowIncomingConnection = false;
    private String mConnectionToken = null;
    private String mLocalID = null;
    private Handshake mHandshake = null;
    private WandSocketServer mWandSocketServer = null;
    private boolean mIsDisposed = false;

    private static class Handshake {
        private static final String APPLICATION_URL = "applicationURL";
        private static final String DESTINATION_ID = "destinationID";
        private static final String PROTOCOL = "protocol";
        private static final String PUBLISHER = "publisher";
        private static final String SOURCE_ID = "sourceID";
        private static final String STATUS = "status";
        private static final String STATUS_SUCCESS = "SUCCESS";
        public static final int TIMEOUT_MILLISECONDS = 30000;
        private static final String VERSION = "version";
        private String mProtocol = WandWebSocket.WEBSOCKET_PROTOCOL;
        private String mVersion = null;
        private String mSourceID = null;
        private String mDestinationID = null;
        private String mPublisher = null;
        private String mApplicationURL = null;

        public String getProtocol() {
            return this.mProtocol;
        }

        public String getVersion() {
            return this.mVersion;
        }

        public String getSourceID() {
            return this.mSourceID;
        }

        public String getDestinationID() {
            return this.mDestinationID;
        }

        public String getPublisher() {
            return this.mPublisher;
        }

        public String getApplicationURL() {
            return this.mApplicationURL;
        }

        private Handshake() {
        }

        public static Handshake parse(String handshakeMessage) throws Exception {
            JSONObject handshakeObject = new JSONObject(handshakeMessage);
            Handshake handshake = new Handshake();
            handshake.mProtocol = handshakeObject.getString(PROTOCOL);
            handshake.mVersion = handshakeObject.getString(VERSION);
            handshake.mSourceID = handshakeObject.getString(SOURCE_ID);
            handshake.mDestinationID = handshakeObject.getString(DESTINATION_ID);
            if (handshakeObject.has(PUBLISHER)) {
                handshake.mPublisher = handshakeObject.getString(PUBLISHER);
            }
            if (handshakeObject.has(APPLICATION_URL)) {
                handshake.mApplicationURL = handshakeObject.getString(APPLICATION_URL);
            }
            return handshake;
        }

        public String getSuccessResponse(String sourceID) throws Exception {
            JSONObject successResponse = new JSONObject();
            successResponse.put(PROTOCOL, WandWebSocket.WEBSOCKET_PROTOCOL);
            successResponse.put(VERSION, this.mVersion);
            successResponse.put(SOURCE_ID, sourceID);
            successResponse.put(DESTINATION_ID, this.mSourceID);
            successResponse.put("status", STATUS_SUCCESS);
            if (Version.isGreaterThanEqualTo(this.mVersion, "1.1.0")) {
                successResponse.put(PUBLISHER, this.mPublisher);
                successResponse.put(APPLICATION_URL, this.mApplicationURL);
            }
            return successResponse.toString();
        }
    }

    private class WandSocketServer extends WebSocketServer {
        private boolean mHasStartedServer;

        public WandSocketServer(InetSocketAddress address) throws UnknownHostException {
            super(address);
            this.mHasStartedServer = false;
        }

        public void start() {
            if (!this.mHasStartedServer) {
                super.start();
                this.mHasStartedServer = true;
            }
        }

        public void stop() throws InterruptedException, IOException {
            if (this.mHasStartedServer) {
                try {
                    super.stop();
                } catch (CancelledKeyException e) {
                }
                this.mHasStartedServer = false;
                if (WandWebSocket.this.mWandSocketServer != null) {
                    if (WandWebSocket.this.mConnection != null) {
                        WandWebSocket.this.forceCloseConnection();
                    }
                    WandWebSocket.this.mWandSocketServer = null;
                    try {
                        WandWebSocket.this.startSocketServer();
                    } catch (Exception e2) {
                    }
                }
            }
        }

        public void onOpen(WebSocket conn, ClientHandshake handshake) {
            synchronized ("OPEN_SYNCHRONIZER") {
                if (WandWebSocket.this.mAllowIncomingConnection && WandWebSocket.this.mConnection == null) {
                    WandWebSocket.this.mConnection = conn;
                    scheduleHandshakeTimer();
                } else {
                    conn.close(Place.TYPE_ADMINISTRATIVE_AREA_LEVEL_3, "AIR Gamepad is already connected");
                }
            }
        }

        private void scheduleHandshakeTimer() {
            try {
                WandWebSocket.this.mHandshakeTimer.schedule(new TimerTask() { // from class: com.adobe.air.wand.connection.WandWebSocket.WandSocketServer.1
                    @Override // java.util.TimerTask, java.lang.Runnable
                    public void run() {
                        synchronized ("OPEN_SYNCHRONIZER") {
                            if (WandWebSocket.this.mConnection != null) {
                                synchronized ("HANDSHAKE_SYNCHRONIZER") {
                                    if (WandWebSocket.this.mHandshake == null) {
                                        WandWebSocket.this.mConnection.close(Place.TYPE_ADMINISTRATIVE_AREA_LEVEL_3, "AIR Gamepad handshake timedout");
                                    }
                                }
                            }
                        }
                    }
                }, 30000L);
            } catch (Exception e) {
            }
        }

        public void onClose(WebSocket conn, int code, String reason, boolean remote) {
            synchronized ("OPEN_SYNCHRONIZER") {
                if (WandWebSocket.this.mConnection == conn) {
                    WandWebSocket.this.mConnection = null;
                    synchronized ("HANDSHAKE_SYNCHRONIZER") {
                        if (WandWebSocket.this.mHandshake != null) {
                            WandWebSocket.this.mHandshake = null;
                            if (WandWebSocket.this.mConnectionListener != null) {
                                WandWebSocket.this.mConnectionListener.onConnectionClose();
                            }
                        }
                    }
                }
            }
        }

        public void onMessage(WebSocket conn, String message) {
            Handshake handshake;
            synchronized ("OPEN_SYNCHRONIZER") {
                if (conn == WandWebSocket.this.mConnection) {
                    synchronized ("HANDSHAKE_SYNCHRONIZER") {
                        if (WandWebSocket.this.mHandshake != null) {
                            if (!message.equals("NO_OP")) {
                                if (WandWebSocket.this.mConnectionListener != null) {
                                    WandWebSocket.this.mConnectionListener.onReceive(message);
                                }
                                return;
                            }
                            return;
                        }
                        String errorMessage = "";
                        try {
                            try {
                                handshake = Handshake.parse(message);
                                WandWebSocket.this.validateHandshake(handshake);
                            } catch (Exception e) {
                                handshake = null;
                                errorMessage = e.getMessage();
                            }
                            if (handshake != null) {
                                WandWebSocket.this.mHandshake = handshake;
                                try {
                                    if (WandWebSocket.this.mConnectionListener != null) {
                                        WandWebSocket.this.mConnectionListener.onConnectionOpen(handshake.getVersion());
                                    }
                                } catch (Exception e2) {
                                    WandWebSocket.this.mHandshake = null;
                                }
                                return;
                            }
                            conn.close(Place.TYPE_ADMINISTRATIVE_AREA_LEVEL_3, "Invalid AIR Gamepad handshake : " + errorMessage);
                        } catch (Exception e3) {
                            throw new Exception("Unable to parse the handshake");
                        }
                    }
                }
            }
        }

        public void onError(WebSocket conn, Exception e) {
            if (WandWebSocket.this.mConnection != null && WandWebSocket.this.mConnection != conn && conn != null) {
                try {
                    conn.close(Place.TYPE_ADMINISTRATIVE_AREA_LEVEL_3, "AIR Gamepad is already connected");
                } catch (Exception e2) {
                }
            }
        }
    }

    public WandWebSocket(Activity activity) throws UnknownHostException {
        this.mHandshakeTimer = null;
        this.mActivity = null;
        this.mActivity = activity;
        this.mHandshakeTimer = new Timer();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void startSocketServer() throws Exception {
        if (this.mWandSocketServer == null) {
            InetSocketAddress localAddress = new InetSocketAddress(getLocalIpAddress(), getPreferredPort());
            this.mWandSocketServer = new WandSocketServer(localAddress);
            this.mWandSocketServer.start();
        }
    }

    private void stopSocketServer() {
        WebSocketServer server = this.mWandSocketServer;
        this.mWandSocketServer = null;
        if (server != null) {
            try {
                server.stop();
            } catch (Exception e) {
            }
        }
    }

    private String constructLocalID() throws Exception {
        InetAddress fullAddress = getLocalIpAddress();
        if (fullAddress == null) {
            return null;
        }
        byte[] ipBytes = fullAddress.getAddress();
        long numToken = (((long) getUnsignedByte(ipBytes[3])) * 1) + (((long) getUnsignedByte(ipBytes[2])) * 256) + (((long) getUnsignedByte(ipBytes[1])) * 65536) + (((long) getUnsignedByte(ipBytes[0])) * 16777216);
        return Long.toString(numToken, 32).toUpperCase();
    }

    @Override // com.adobe.air.wand.connection.Connection
    public void connect() throws Exception {
        if (this.mIsDisposed) {
            throw new Exception("Connection has been disposed");
        }
        if (this.mAllowIncomingConnection) {
            throw new Exception("Connection is already established");
        }
        this.mAllowIncomingConnection = true;
        if (this.mWandSocketServer == null) {
            startSocketServer();
        }
        this.mLocalID = constructLocalID();
        this.mConnectionToken = this.mLocalID;
        if (this.mConnectionListener != null) {
            this.mConnectionListener.updateConnectionToken(getConnectionToken());
        }
        if (this.mConnectionListener != null) {
            this.mConnectionListener.onConnectSuccess();
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void forceCloseConnection() {
        WebSocket conn = this.mConnection;
        this.mWandSocketServer.onClose(this.mConnection, 1001, "AIR Gamepad has closed", false);
        conn.close(1001, "AIR Gamepad has closed");
    }

    @Override // com.adobe.air.wand.connection.Connection
    public void disconnect() throws Exception {
        if (this.mIsDisposed) {
            throw new Exception("Connection has been disposed");
        }
        if (!this.mAllowIncomingConnection) {
            throw new Exception("Connection is not established");
        }
        if (this.mConnection != null) {
            forceCloseConnection();
        }
        stopSocketServer();
        this.mAllowIncomingConnection = false;
        if (this.mConnectionListener != null) {
            this.mConnectionListener.onDisconnectSuccess();
        }
    }

    @Override // com.adobe.air.wand.connection.Connection
    public String getConnectionToken() throws Exception {
        if (this.mIsDisposed) {
            throw new Exception("Connection has been disposed");
        }
        if (this.mAllowIncomingConnection) {
            return this.mConnectionToken == null ? "" : this.mConnectionToken;
        }
        throw new Exception("Connection is not established");
    }

    @Override // com.adobe.air.wand.connection.Connection
    public void registerListener(Connection.Listener listener) throws Exception {
        if (this.mIsDisposed) {
            throw new Exception("Connection has been disposed");
        }
        if (listener == null) {
            throw new Exception("Invalid Connection.Listener");
        }
        if (this.mConnectionListener != null) {
            throw new Exception("A listener is already registered");
        }
        this.mConnectionListener = listener;
    }

    @Override // com.adobe.air.wand.connection.Connection
    public void unregisterListener() {
        this.mConnectionListener = null;
    }

    @Override // com.adobe.air.wand.connection.Connection
    public void send(String message) throws Exception {
        if (this.mIsDisposed) {
            throw new Exception("Connection has been disposed");
        }
        if (this.mConnection != null) {
            try {
                this.mConnection.send(message);
            } catch (Throwable th) {
                throw new Exception("Unable to send Message");
            }
        }
    }

    private InetAddress getWiFiIpAddress() throws UnknownHostException {
        WifiInfo wifiInfo;
        int ip;
        WifiManager wifiManager = (WifiManager) this.mActivity.getApplicationContext().getSystemService("wifi");
        if (wifiManager == null || (wifiInfo = wifiManager.getConnectionInfo()) == null || (ip = wifiInfo.getIpAddress()) == 0) {
            return null;
        }
        String ipString = String.format("%d.%d.%d.%d", Integer.valueOf(ip & 255), Integer.valueOf((ip >> 8) & 255), Integer.valueOf((ip >> 16) & 255), Integer.valueOf((ip >> 24) & 255));
        return InetAddress.getByName(ipString);
    }

    private InetAddress getWiFiHotspotIpAddress() throws SocketException, UnknownHostException {
        WifiManager wifiManager;
        WifiInfo wifiInfo;
        ConnectivityManager connMgr = (ConnectivityManager) this.mActivity.getSystemService("connectivity");
        if (connMgr == null || (wifiManager = (WifiManager) this.mActivity.getApplicationContext().getSystemService("wifi")) == null) {
            return null;
        }
        Method[] wmMethods = wifiManager.getClass().getDeclaredMethods();
        boolean isWifiApEnabled = false;
        int length = wmMethods.length;
        int i = 0;
        while (true) {
            int i2 = i;
            if (i2 >= length) {
                break;
            }
            Method method = wmMethods[i2];
            if (method.getName().equals("isWifiApEnabled")) {
                try {
                    if (((Boolean) method.invoke(wifiManager, new Object[0])).booleanValue()) {
                        isWifiApEnabled = true;
                    }
                } catch (IllegalAccessException e) {
                } catch (IllegalArgumentException e2) {
                } catch (InvocationTargetException e3) {
                }
            }
            i = i2 + 1;
        }
        if (!isWifiApEnabled || (wifiInfo = wifiManager.getConnectionInfo()) == null) {
            return null;
        }
        String wiFiMAC = wifiInfo.getMacAddress().toLowerCase();
        byte[] wifiMACBytes = new byte[6];
        if (wiFiMAC.indexOf(":") == -1 && wiFiMAC.length() == 12) {
            for (int i3 = 0; i3 < wifiMACBytes.length; i3++) {
                wifiMACBytes[i3] = (byte) Integer.parseInt(wiFiMAC.substring(i3 * 2, (i3 * 2) + 2), 16);
            }
        } else {
            String[] hex = wiFiMAC.split(":");
            for (int i4 = 0; i4 < wifiMACBytes.length && i4 < hex.length; i4++) {
                wifiMACBytes[i4] = (byte) Integer.parseInt(hex[i4], 16);
            }
        }
        Enumeration<NetworkInterface> en = NetworkInterface.getNetworkInterfaces();
        while (en.hasMoreElements()) {
            NetworkInterface intf = en.nextElement();
            Enumeration<InetAddress> enumIpAddr = intf.getInetAddresses();
            while (enumIpAddr.hasMoreElements()) {
                InetAddress inetAddress = enumIpAddr.nextElement();
                if (!inetAddress.isLoopbackAddress() && InetAddressUtils.isIPv4Address(inetAddress.getHostAddress())) {
                    try {
                        byte[] mac = intf.getHardwareAddress();
                        if (mac != null && mac.length == 6) {
                            boolean macMatches = true;
                            for (int i5 = 0; i5 < mac.length; i5++) {
                                if (mac[i5] != wifiMACBytes[i5]) {
                                    macMatches = false;
                                    break;
                                }
                            }
                            if (macMatches) {
                                return inetAddress;
                            }
                        }
                    } catch (SocketException e4) {
                    }
                }
            }
        }
        return null;
    }

    private InetAddress getLocalIpAddress() {
        try {
            InetAddress ipAddress = getWiFiIpAddress();
            return ipAddress == null ? getWiFiHotspotIpAddress() : ipAddress;
        } catch (Exception e) {
            return null;
        }
    }

    private int getPreferredPort() {
        return 1234;
    }

    private int getUnsignedByte(byte value) {
        return value >= 0 ? value : value + 256;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void validateHandshake(Handshake handshake) throws Exception {
        if (handshake == null) {
            throw new Exception("Handshake is null");
        }
        String version = handshake.getVersion();
        if (!Pattern.matches("\\d+\\.\\d+\\.\\d+", version)) {
            throw new Exception("Invalid version format");
        }
        if (Version.isGreaterThan(version, "1.1.0") || !Version.isGreaterThanEqualTo(version, Version.V1_0_0)) {
            throw new Exception("Unsupported version");
        }
        if (!WEBSOCKET_PROTOCOL.equals(handshake.getProtocol())) {
            throw new Exception("Invalid protocol");
        }
        if (!this.mLocalID.equals(handshake.getDestinationID())) {
            throw new Exception("Invalid destinationID");
        }
        if (Version.isGreaterThanEqualTo(version, "1.1.0")) {
            if (handshake.getPublisher() == null) {
                throw new Exception("Invalid publisher");
            }
            String appURL = handshake.getApplicationURL();
            if (appURL == null) {
                throw new Exception("Invalid applicationURL");
            }
            try {
                new URL(appURL);
            } catch (Exception e) {
                throw new Exception("Invalid applicationURL");
            }
        }
    }

    @Override // com.adobe.air.wand.connection.Connection
    public void onConnectionChanged() {
        if (!this.mIsDisposed && this.mAllowIncomingConnection) {
            try {
                String currentLocalID = constructLocalID();
                if (this.mLocalID != null || currentLocalID != null) {
                    if (this.mLocalID == null || currentLocalID == null || !this.mLocalID.equals(currentLocalID)) {
                        disconnect();
                        connect();
                    }
                }
            } catch (Exception e) {
            }
        }
    }

    private class ConnectPingTask extends AsyncTask<String, Integer, Long> {
        private ConnectPingTask() {
        }

        /* JADX INFO: Access modifiers changed from: protected */
        @Override // android.os.AsyncTask
        public Long doInBackground(String... requestStrings) {
            if (requestStrings == null || requestStrings.length < 1) {
                return 0L;
            }
            try {
                HttpUriRequest httpGet = new HttpGet(requestStrings[0]);
                HttpClient httpclient = new DefaultHttpClient();
                httpclient.execute(httpGet);
                return 0L;
            } catch (Exception e) {
                return -1L;
            }
        }

        /* JADX INFO: Access modifiers changed from: protected */
        @Override // android.os.AsyncTask
        public void onProgressUpdate(Integer... progress) {
        }

        /* JADX INFO: Access modifiers changed from: protected */
        @Override // android.os.AsyncTask
        public void onPostExecute(Long result) {
        }
    }

    private void pingServerOnConnect(String publisher, String applicationURL) throws Exception {
        if (publisher == null || applicationURL == null) {
            new ConnectPingTask().execute(CONNECT_PING_URL);
        } else {
            new ConnectPingTask().execute("http://dh8vjmvwgc27o.cloudfront.net/AIRGamepad/connect_ping.txt?publisher=" + URLEncoder.encode(publisher, "UTF-8") + "&applicationURL=" + URLEncoder.encode(applicationURL, "UTF-8"));
        }
    }

    @Override // com.adobe.air.wand.connection.Connection
    public void onReadyForConnection() throws Exception {
        if (this.mHandshake == null || this.mLocalID == null) {
            throw new Exception("Invalid state at onReadyForConnection callback.");
        }
        this.mConnection.send(this.mHandshake.getSuccessResponse(this.mLocalID));
        pingServerOnConnect(this.mHandshake.mPublisher, this.mHandshake.mApplicationURL);
    }

    public void dispose() throws Exception {
        if (!this.mIsDisposed) {
            this.mIsDisposed = true;
            if (this.mAllowIncomingConnection) {
                disconnect();
            }
            unregisterListener();
            if (this.mConnection != null) {
                this.mConnection.close(1001, "AIR Gamepad has closed");
            }
            this.mConnection = null;
            this.mHandshake = null;
            if (this.mHandshakeTimer != null) {
                this.mHandshakeTimer.cancel();
                this.mHandshakeTimer.purge();
            }
            this.mHandshakeTimer = null;
            this.mWandSocketServer = null;
            this.mActivity = null;
        }
    }
}
