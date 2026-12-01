package com.adobe.air;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.DialogInterface;
import android.content.res.Resources;
import android.net.http.SslCertificate;
import android.view.KeyEvent;
import android.view.LayoutInflater;
import android.view.View;
import android.widget.Button;
import android.widget.TextView;
import com.adobe.air.utils.Utils;
import java.util.concurrent.locks.Condition;
import java.util.concurrent.locks.Lock;
import java.util.concurrent.locks.ReentrantLock;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class SSLSecurityDialog {
    public static final String TAG = SSLSecurityDialog.class.toString();
    private static final String USER_ACTION_TRUST_ALWAYS = "always";
    private static final String USER_ACTION_TRUST_NONE = "none";
    private static final String USER_ACTION_TRUST_SESSION = "session";
    private String m_useraction = null;
    private Lock m_lock = new ReentrantLock();
    private Condition m_condition = this.m_lock.newCondition();

    public String show(String server, byte[] cert) {
        ShowSSLDialog(server, cert, null, false);
        if (this.m_useraction != null) {
        }
        return this.m_useraction;
    }

    public void ShowSSLDialog(String server, byte[] cert, SslCertificate sslCert, boolean showTrustAlwaysButton) {
        Certificate certificate;
        AndroidActivityWrapper act = AndroidActivityWrapper.GetAndroidActivityWrapper();
        Activity mainActivity = act.getActivity();
        if (mainActivity == null) {
            mainActivity = act.WaitForNewActivity();
        }
        final AndroidAlertDialog dialog = new AndroidAlertDialog(mainActivity);
        AlertDialog.Builder sslDialogBuilder = dialog.GetAlertDialogBuilder();
        LayoutInflater inflater = mainActivity.getLayoutInflater();
        Resources runtimeResources = mainActivity.getResources();
        View view = Utils.GetLayoutView("ssl_certificate_warning", runtimeResources, inflater);
        if (view != null) {
            Resources viewResources = view.getResources();
            TextView serverText = (TextView) Utils.GetWidgetInViewByNameFromPackage("ServerName", viewResources, view);
            serverText.setText(((Object) serverText.getText()) + " " + server);
            if (cert != null) {
                certificate = new Certificate();
                certificate.setCertificate(cert);
            } else {
                certificate = new Certificate(sslCert);
            }
            String certificateDetails = Utils.GetResourceString("IDA_CERTIFICATE_DETAILS", runtimeResources);
            String formattedCertificateDetails = String.format(certificateDetails, certificate.getIssuedToCommonName(), certificate.getIssuedToOrganization(), certificate.getIssuedToOrganizationalUnit(), certificate.getIssuedByCommonName(), certificate.getIssuedByOrganization(), certificate.getIssuedByOrganizationalUnit(), certificate.getIssuedOn(), certificate.getExpiresOn());
            TextView certDetails = (TextView) Utils.GetWidgetInViewByNameFromPackage("CertificateDetails", viewResources, view);
            certDetails.setText(formattedCertificateDetails, TextView.BufferType.SPANNABLE);
            Button neutralButton = (Button) Utils.GetWidgetInViewByNameFromPackage("NeutralButton", viewResources, view);
            neutralButton.setOnClickListener(new View.OnClickListener() { // from class: com.adobe.air.SSLSecurityDialog.1
                @Override // android.view.View.OnClickListener
                public void onClick(View view2) {
                    SSLSecurityDialog.this.SetUserAction(SSLSecurityDialog.USER_ACTION_TRUST_SESSION);
                    dialog.dismiss();
                }
            });
            Button positiveButton = (Button) Utils.GetWidgetInViewByNameFromPackage("PositiveButton", viewResources, view);
            if (showTrustAlwaysButton) {
                positiveButton.setOnClickListener(new View.OnClickListener() { // from class: com.adobe.air.SSLSecurityDialog.2
                    @Override // android.view.View.OnClickListener
                    public void onClick(View view2) {
                        SSLSecurityDialog.this.SetUserAction(SSLSecurityDialog.USER_ACTION_TRUST_ALWAYS);
                        dialog.dismiss();
                    }
                });
                positiveButton.setVisibility(0);
            } else {
                positiveButton.setVisibility(8);
            }
            Button negativeButton = (Button) Utils.GetWidgetInViewByNameFromPackage("NegativeButton", viewResources, view);
            negativeButton.setOnClickListener(new View.OnClickListener() { // from class: com.adobe.air.SSLSecurityDialog.3
                @Override // android.view.View.OnClickListener
                public void onClick(View view2) {
                    SSLSecurityDialog.this.SetUserAction(SSLSecurityDialog.USER_ACTION_TRUST_NONE);
                    dialog.dismiss();
                }
            });
            sslDialogBuilder.setView(view);
            sslDialogBuilder.setOnKeyListener(new DialogInterface.OnKeyListener() { // from class: com.adobe.air.SSLSecurityDialog.4
                @Override // android.content.DialogInterface.OnKeyListener
                public boolean onKey(DialogInterface arg0, int arg1, KeyEvent event) {
                    if (event.getKeyCode() == 4) {
                        SSLSecurityDialog.this.SetUserAction(SSLSecurityDialog.USER_ACTION_TRUST_NONE);
                        return false;
                    }
                    return false;
                }
            });
            mainActivity.runOnUiThread(new Runnable() { // from class: com.adobe.air.SSLSecurityDialog.5
                @Override // java.lang.Runnable
                public void run() {
                    dialog.show();
                    dialog.setFullScreen();
                }
            });
            this.m_lock.lock();
            try {
                if (this.m_useraction == null) {
                    this.m_condition.await();
                }
            } catch (InterruptedException e) {
            } finally {
                this.m_lock.unlock();
            }
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void SetUserAction(String action) {
        this.m_lock.lock();
        this.m_useraction = action;
        this.m_condition.signal();
        this.m_lock.unlock();
    }

    public String show(String server, SslCertificate certificate) {
        ShowSSLDialog(server, null, certificate, false);
        if (this.m_useraction != null) {
        }
        return this.m_useraction;
    }

    public String getUserAction() {
        return this.m_useraction;
    }
}
