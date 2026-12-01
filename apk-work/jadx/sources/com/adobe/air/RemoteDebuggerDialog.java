package com.adobe.air;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.DialogInterface;
import android.view.ViewGroup;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class RemoteDebuggerDialog {
    private final Activity mActivity;

    RemoteDebuggerDialog(Activity act) {
        this.mActivity = act;
    }

    public void createAndShowDialog(String hostOrIPaddress) {
        LinearLayout pLayout = new LinearLayout(this.mActivity);
        pLayout.setLayoutParams(new ViewGroup.LayoutParams(-1, -1));
        pLayout.setOrientation(1);
        TextView pText = new TextView(this.mActivity);
        String helpString = "";
        if (hostOrIPaddress.length() > 0) {
            helpString = AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_DEBUGGER_ERROR_MESSAGE).replaceFirst("%1", hostOrIPaddress) + "\n";
        }
        pText.setText(helpString + AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_DEBUGGER_ENTERIP_MESSAGE));
        pText.setLayoutParams(new ViewGroup.LayoutParams(-1, -1));
        pText.setPadding(20, 20, 20, 20);
        final EditText pTextinput = new EditText(this.mActivity);
        pTextinput.setLayoutParams(new ViewGroup.LayoutParams(-1, -1));
        pTextinput.setHeight(30);
        pTextinput.setWidth(25);
        pLayout.addView(pText);
        pLayout.addView(pTextinput);
        AlertDialog.Builder mInputDialog = new AlertDialog.Builder(this.mActivity);
        mInputDialog.setView(pLayout);
        mInputDialog.setTitle(AndroidConstants.ADOBE_AIR);
        mInputDialog.setPositiveButton(AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_OK), new DialogInterface.OnClickListener() { // from class: com.adobe.air.RemoteDebuggerDialog.1
            @Override // android.content.DialogInterface.OnClickListener
            public void onClick(DialogInterface dialog, int whichButton) {
                String ipOrHost = pTextinput.getText().toString();
                RemoteDebuggerDialog.this.gotResultFromDialog(true, ipOrHost);
            }
        });
        mInputDialog.setNegativeButton(AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_CANCEL), new DialogInterface.OnClickListener() { // from class: com.adobe.air.RemoteDebuggerDialog.2
            @Override // android.content.DialogInterface.OnClickListener
            public void onClick(DialogInterface dialog, int whichButton) {
                RemoteDebuggerDialog.this.gotResultFromDialog(false, null);
            }
        });
        mInputDialog.setOnCancelListener(new DialogInterface.OnCancelListener() { // from class: com.adobe.air.RemoteDebuggerDialog.3
            @Override // android.content.DialogInterface.OnCancelListener
            public void onCancel(DialogInterface dialog) {
                RemoteDebuggerDialog.this.gotResultFromDialog(false, null);
            }
        });
        mInputDialog.show();
    }

    public void gotResultFromDialog(boolean button, String ipOrHost) {
        AndroidActivityWrapper actWrapper = AndroidActivityWrapper.GetAndroidActivityWrapper();
        actWrapper.gotResultFromDialog(button, ipOrHost);
    }
}
