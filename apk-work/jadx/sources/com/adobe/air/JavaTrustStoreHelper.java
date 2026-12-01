package com.adobe.air;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileNotFoundException;
import java.io.IOException;
import java.io.RandomAccessFile;
import java.security.KeyStore;
import java.security.cert.CertificateEncodingException;
import java.security.cert.CertificateFactory;
import java.security.cert.X509Certificate;
import javax.net.ssl.TrustManager;
import javax.net.ssl.TrustManagerFactory;
import javax.net.ssl.X509TrustManager;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class JavaTrustStoreHelper {
    private static final String LOG_TAG = "JavaTrustStoreHelper";
    private static SystemKeyStoreManager mSystemKeyStoreMgr = initSystemKeyStoreMgr();

    private interface SystemKeyStoreManager {
        KeyStore getKeyStore();

        long getTimestamp();
    }

    private static class SystemKeyStoreManager_stub implements SystemKeyStoreManager {
        private SystemKeyStoreManager_stub() {
        }

        @Override // com.adobe.air.JavaTrustStoreHelper.SystemKeyStoreManager
        public KeyStore getKeyStore() {
            return null;
        }

        @Override // com.adobe.air.JavaTrustStoreHelper.SystemKeyStoreManager
        public long getTimestamp() {
            return 0L;
        }
    }

    private static class SystemKeyStoreManager_sysprop implements SystemKeyStoreManager {
        private static final String kTheProp = "javax.net.ssl.trustStore";

        private SystemKeyStoreManager_sysprop() {
        }

        public static boolean isValid() {
            String propValue = System.getProperty(kTheProp);
            return propValue != null;
        }

        @Override // com.adobe.air.JavaTrustStoreHelper.SystemKeyStoreManager
        public KeyStore getKeyStore() {
            File newFile;
            try {
                KeyStore keyStore = KeyStore.getInstance(KeyStore.getDefaultType());
                String theProp = System.getProperty(kTheProp);
                if (theProp == null || (newFile = new File(theProp)) == null) {
                    return null;
                }
                FileInputStream fis = new FileInputStream(newFile);
                keyStore.load(fis, null);
                return keyStore;
            } catch (Exception e) {
                return null;
            }
        }

        @Override // com.adobe.air.JavaTrustStoreHelper.SystemKeyStoreManager
        public long getTimestamp() {
            String javaTrustStoreFileName = System.getProperty(kTheProp);
            File f = new File(javaTrustStoreFileName);
            return f.lastModified();
        }
    }

    private static class SystemKeyStoreManager_files implements SystemKeyStoreManager {
        private static final String kDirectoryPath = "/system/etc/security/cacerts";
        private int mNumFilesWhenCreated;

        private SystemKeyStoreManager_files() {
            this.mNumFilesWhenCreated = -1;
        }

        public static boolean isValid() {
            boolean exists = new File(kDirectoryPath).exists();
            return exists;
        }

        @Override // com.adobe.air.JavaTrustStoreHelper.SystemKeyStoreManager
        public long getTimestamp() {
            String[] files = getFileListing();
            if (this.mNumFilesWhenCreated != -1 && files.length != this.mNumFilesWhenCreated) {
                return Long.MAX_VALUE;
            }
            long newestFileTime = 0;
            for (String str : files) {
                String fullPath = "/system/etc/security/cacerts/" + str;
                File f = new File(fullPath);
                long lastModified = f.lastModified();
                newestFileTime = Math.max(lastModified, newestFileTime);
            }
            return newestFileTime;
        }

        private static String[] getFileListing() {
            File dir = new File(kDirectoryPath);
            String[] files = dir.list();
            return files;
        }

        @Override // com.adobe.air.JavaTrustStoreHelper.SystemKeyStoreManager
        public KeyStore getKeyStore() {
            try {
                KeyStore keyStore = KeyStore.getInstance(KeyStore.getDefaultType());
                keyStore.load(null);
                CertificateFactory certFactory = CertificateFactory.getInstance("X.509");
                String[] files = getFileListing();
                this.mNumFilesWhenCreated = files.length;
                for (int i = 0; i < files.length; i++) {
                    String fileName = files[i];
                    String filePath = "/system/etc/security/cacerts/" + fileName;
                    File newFile = new File(filePath);
                    FileInputStream fis = new FileInputStream(newFile);
                    java.security.cert.Certificate newCert = certFactory.generateCertificate(fis);
                    String alias = String.valueOf(i);
                    keyStore.setCertificateEntry(alias, newCert);
                }
                return keyStore;
            } catch (Exception e) {
                this.mNumFilesWhenCreated = -1;
                return null;
            }
        }
    }

    private static boolean isAirCertBundleStale(String airCertBundleName) {
        File airCertBundle = new File(airCertBundleName);
        return !airCertBundle.exists() || mSystemKeyStoreMgr.getTimestamp() > airCertBundle.lastModified();
    }

    private static SystemKeyStoreManager initSystemKeyStoreMgr() {
        if (SystemKeyStoreManager_sysprop.isValid()) {
            return new SystemKeyStoreManager_sysprop();
        }
        if (SystemKeyStoreManager_files.isValid()) {
            return new SystemKeyStoreManager_files();
        }
        return new SystemKeyStoreManager_stub();
    }

    private static long getTrustStoreTimestamp() {
        return mSystemKeyStoreMgr.getTimestamp();
    }

    private static TrustManagerFactory getX509TrustManagerFactory() {
        try {
            TrustManagerFactory tmf = TrustManagerFactory.getInstance("X509");
            KeyStore kStore = mSystemKeyStoreMgr.getKeyStore();
            tmf.init(kStore);
            return tmf;
        } catch (Exception e) {
            return null;
        }
    }

    private static X509TrustManager getX509TrustManager() {
        TrustManagerFactory tmf = getX509TrustManagerFactory();
        if (tmf == null) {
            return null;
        }
        TrustManager[] systemTMs = tmf.getTrustManagers();
        for (int i = 0; i < systemTMs.length; i++) {
            if (systemTMs[i] instanceof X509TrustManager) {
                X509TrustManager x509TM = (X509TrustManager) systemTMs[i];
                return x509TM;
            }
        }
        return null;
    }

    public static void copyTimestamp(String src, String dst) {
        try {
            File s = new File(src);
            File d = new File(dst);
            d.setLastModified(s.lastModified());
        } catch (IllegalArgumentException e) {
        } catch (SecurityException e2) {
        }
    }

    private static int dumpAcceptedIssuersToFile(X509TrustManager tm, RandomAccessFile f) throws IOException, CertificateEncodingException {
        X509Certificate[] caCert = tm.getAcceptedIssuers();
        for (X509Certificate x509Certificate : caCert) {
            byte[] certBuffer = x509Certificate.getEncoded();
            f.writeInt(certBuffer.length);
            f.write(certBuffer);
        }
        f.getFD().sync();
        return caCert.length;
    }

    public static boolean enumerateRootCAs(String airCertBundleFile, String tempFileForJava) {
        X509TrustManager tm;
        boolean rv = false;
        if (!isAirCertBundleStale(airCertBundleFile) || (tm = getX509TrustManager()) == null) {
            return false;
        }
        try {
            File tempFile = new File(tempFileForJava);
            RandomAccessFile rndAccessFile = new RandomAccessFile(tempFile, "rw");
            rndAccessFile.setLength(0L);
            dumpAcceptedIssuersToFile(tm, rndAccessFile);
            tempFile.setLastModified(getTrustStoreTimestamp());
            rndAccessFile.close();
            rv = true;
        } catch (FileNotFoundException e) {
        } catch (IOException e2) {
        } catch (IllegalArgumentException e3) {
        } catch (SecurityException e4) {
        } catch (CertificateEncodingException e5) {
        }
        return rv;
    }
}
