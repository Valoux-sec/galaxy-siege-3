package com.adobe.air;

import air.air.galaxysiege2.myplayyard.com.R;
import android.app.Activity;
import android.app.AlertDialog;
import android.content.DialogInterface;
import android.view.ViewGroup;
import android.widget.LinearLayout;
import android.widget.TextView;

/* JADX INFO: loaded from: classes.dex */
public final class ListenErrorDialog {
    private final Activity mActivity;
    private final String mDebuggerPort;
    private final int PADDING_LENGTH = 20;
    private final int ICON_ERROR = R.drawable.banner;

    ListenErrorDialog(Activity act, int debuggerPort) {
        this.mActivity = act;
        this.mDebuggerPort = Integer.toString(debuggerPort);
    }

    public void createAndShowDialog() {
        LinearLayout pLayout = new LinearLayout(this.mActivity);
        pLayout.setLayoutParams(new ViewGroup.LayoutParams(-1, -1));
        TextView pText = new TextView(this.mActivity);
        pText.setText(AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_DEBUGGER_LISTEN_ERROR_MESSAGE).replaceFirst("%1", this.mDebuggerPort));
        pText.setLayoutParams(new ViewGroup.LayoutParams(-2, -1));
        pText.setPadding(20, 20, 20, 20);
        pLayout.addView(pText);
        AlertDialog.Builder mInputDialog = new AlertDialog.Builder(this.mActivity);
        mInputDialog.setIcon(R.drawable.banner);
        mInputDialog.setView(pLayout);
        mInputDialog.setTitle(AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_DEBUGGER_LISTEN_ERROR_TITLE));
        mInputDialog.setPositiveButton(AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_CANCEL), new DialogInterface.OnClickListener() { // from class: com.adobe.air.ListenErrorDialog.1
            @Override // android.content.DialogInterface.OnClickListener
            public void onClick(DialogInterface dialog, int whichButton) {
                ListenErrorDialog.this.gotResultFromDialog(false);
            }
        });
        mInputDialog.setNegativeButton(AndroidLocale.GetLocalizedString(AndroidLocale.STRING_ID.IDA_CONTINUE), new DialogInterface.OnClickListener() { // from class: com.adobe.air.ListenErrorDialog.2
            @Override // android.content.DialogInterface.OnClickListener
            public void onClick(DialogInterface dialog, int whichButton) {
                ListenErrorDialog.this.gotResultFromDialog(true);
            }
        });
        mInputDialog.setOnCancelListener(new DialogInterface.OnCancelListener() { // from class: com.adobe.air.ListenErrorDialog.3
            @Override // android.content.DialogInterface.OnCancelListener
            public void onCancel(DialogInterface dialog) {
                ListenErrorDialog.this.gotResultFromDialog(false);
            }
        });
        mInputDialog.show();
    }

    public void gotResultFromDialog(boolean ok) {
        AndroidActivityWrapper actWrapper = AndroidActivityWrapper.GetAndroidActivityWrapper();
        if (ok) {
            actWrapper.gotResultFromDialog(false, "");
        } else {
            exitGracefully();
        }
    }

    private void exitGracefully() {
        System.exit(0);
    }
}
