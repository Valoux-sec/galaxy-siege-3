package com.adobe.air;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.IntentFilter;
import android.os.AsyncTask;
import android.os.Bundle;
import android.os.Handler;
import android.view.KeyEvent;
import java.net.InetAddress;
import java.net.Socket;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class RemoteDebuggerListenerDialog extends Activity {
    private BroadcastReceiver mReceiver;
    private int debuggerPort = -1;
    private int count = 0;
    private Handler mHandler = new Handler();
    private AlertDialog mWaitDialog = null;
    private Runnable mCheckAgain = null;
    private Activity mActivity = null;
    private final String LOG_TAG = getClass().getName();

    private enum DialogState {
        StateRuntimeNotReady,
        StateRuntimeWaitingForDebugger,
        StateRuntimeTimedOut
    }

    static /* synthetic */ int access$608(RemoteDebuggerListenerDialog x0) {
        int i = x0.count;
        x0.count = i + 1;
        return i;
    }

    @Override // android.app.Activity
    public void onCreate(Bundle savedInstanceState) {
        final String dialogMessage = getString(R.string.IDA_APP_WAITING_DEBUGGER_WARNING);
        final String timeOutMessage = getString(R.string.IDA_APP_DEBUGGER_TIMEOUT_INFO);
        this.mActivity = this;
        super.onCreate(savedInstanceState);
        Bundle extras = getIntent().getExtras();
        this.debuggerPort = extras != null ? extras.getInt("debuggerPort") : 7936;
        this.mWaitDialog = new AlertDialog.Builder(this).create();
        String message = String.format(dialogMessage, 60);
        this.mReceiver = new BroadcastReceiver() { // from class: com.adobe.air.RemoteDebuggerListenerDialog.1
            @Override // android.content.BroadcastReceiver
            public void onReceive(Context context, Intent intent) {
                if (!isInitialStickyBroadcast()) {
                    Bundle extras2 = RemoteDebuggerListenerDialog.this.getIntent().getExtras();
                    int dPort = extras2 != null ? extras2.getInt("debuggerPort") : 7936;
                    if (dPort == RemoteDebuggerListenerDialog.this.debuggerPort) {
                        RemoteDebuggerListenerDialog.this.dismissDialog();
                    }
                }
            }
        };
        IntentFilter filter = new IntentFilter("android.intent.action.MAIN");
        filter.addCategory("RemoteDebuggerListenerDialogClose");
        registerReceiver(this.mReceiver, filter);
        this.mWaitDialog = createDialog(getString(R.string.IDA_APP_WAITING_DEBUGGER_TITLE), message, getString(R.string.button_cancel), new DialogInterface.OnClickListener() { // from class: com.adobe.air.RemoteDebuggerListenerDialog.2
            @Override // android.content.DialogInterface.OnClickListener
            public void onClick(DialogInterface dialog, int whichButton) {
                RemoteDebuggerListenerDialog.this.mHandler.removeCallbacks(RemoteDebuggerListenerDialog.this.mCheckAgain);
                RemoteDebuggerListenerDialog.this.closeListeningDebuggerSocket();
                RemoteDebuggerListenerDialog.this.unregisterReceiver(RemoteDebuggerListenerDialog.this.mReceiver);
                RemoteDebuggerListenerDialog.this.mReceiver = null;
                dialog.cancel();
                RemoteDebuggerListenerDialog.this.finish();
            }
        }, new DialogInterface.OnKeyListener() { // from class: com.adobe.air.RemoteDebuggerListenerDialog.3
            @Override // android.content.DialogInterface.OnKeyListener
            public boolean onKey(DialogInterface dialog, int keyCode, KeyEvent event) {
                if (keyCode == 4) {
                    RemoteDebuggerListenerDialog.this.mHandler.removeCallbacks(RemoteDebuggerListenerDialog.this.mCheckAgain);
                    RemoteDebuggerListenerDialog.this.closeListeningDebuggerSocket();
                    RemoteDebuggerListenerDialog.this.unregisterReceiver(RemoteDebuggerListenerDialog.this.mReceiver);
                    RemoteDebuggerListenerDialog.this.mReceiver = null;
                    dialog.cancel();
                    RemoteDebuggerListenerDialog.this.finish();
                    return false;
                }
                return false;
            }
        });
        this.count = 0;
        this.mCheckAgain = new Runnable() { // from class: com.adobe.air.RemoteDebuggerListenerDialog.4
            @Override // java.lang.Runnable
            public void run() {
                if (RemoteDebuggerListenerDialog.this.count >= 60) {
                    RemoteDebuggerListenerDialog.this.mHandler.removeCallbacks(this);
                    RemoteDebuggerListenerDialog.this.mWaitDialog.cancel();
                    if (RemoteDebuggerListenerDialog.this.mReceiver != null) {
                        RemoteDebuggerListenerDialog.this.unregisterReceiver(RemoteDebuggerListenerDialog.this.mReceiver);
                        RemoteDebuggerListenerDialog.this.mReceiver = null;
                    }
                    final DialogInterface.OnClickListener dialogButtonHandler = new DialogInterface.OnClickListener() { // from class: com.adobe.air.RemoteDebuggerListenerDialog.4.1
                        @Override // android.content.DialogInterface.OnClickListener
                        public void onClick(DialogInterface dialog, int whichButton) {
                            RemoteDebuggerListenerDialog.this.closeListeningDebuggerSocket();
                            dialog.cancel();
                            RemoteDebuggerListenerDialog.this.finish();
                        }
                    };
                    RemoteDebuggerListenerDialog.this.mWaitDialog = RemoteDebuggerListenerDialog.this.createDialog(AndroidConstants.ADOBE_AIR, timeOutMessage, RemoteDebuggerListenerDialog.this.getString(R.string.button_continue), dialogButtonHandler, new DialogInterface.OnKeyListener() { // from class: com.adobe.air.RemoteDebuggerListenerDialog.4.2
                        @Override // android.content.DialogInterface.OnKeyListener
                        public boolean onKey(DialogInterface dialog, int keyCode, KeyEvent event) {
                            if (keyCode == 4) {
                                dialogButtonHandler.onClick(dialog, -1);
                                return false;
                            }
                            return false;
                        }
                    });
                    RemoteDebuggerListenerDialog.this.mWaitDialog.show();
                    return;
                }
                String message2 = String.format(dialogMessage, Integer.valueOf(60 - RemoteDebuggerListenerDialog.this.count));
                RemoteDebuggerListenerDialog.access$608(RemoteDebuggerListenerDialog.this);
                RemoteDebuggerListenerDialog.this.mWaitDialog.setMessage(message2);
                RemoteDebuggerListenerDialog.this.mHandler.postDelayed(this, 1000L);
            }
        };
        this.mHandler.postDelayed(this.mCheckAgain, 1000L);
        this.mWaitDialog.show();
    }

    /* JADX INFO: Access modifiers changed from: private */
    public AlertDialog createDialog(CharSequence title, CharSequence message, CharSequence positiveButtonText, DialogInterface.OnClickListener positiveClickListener, DialogInterface.OnKeyListener keyListener) {
        AlertDialog dialog = new AlertDialog.Builder(this.mActivity).create();
        dialog.setTitle(title);
        dialog.setMessage(message);
        dialog.setButton(-1, positiveButtonText, positiveClickListener);
        dialog.setOnKeyListener(keyListener);
        dialog.setCancelable(true);
        return dialog;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void closeListeningDebuggerSocket() {
        AsyncTask<Integer, Integer, Integer> debuggerStopTask = new AsyncTask<Integer, Integer, Integer>() { // from class: com.adobe.air.RemoteDebuggerListenerDialog.5
            /* JADX INFO: Access modifiers changed from: protected */
            @Override // android.os.AsyncTask
            public Integer doInBackground(Integer... ports) {
                try {
                    new Socket(InetAddress.getLocalHost(), ports[0].intValue()).close();
                } catch (Exception e) {
                }
                return 0;
            }
        };
        debuggerStopTask.execute(Integer.valueOf(this.debuggerPort));
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void dismissDialog() {
        if (this.mWaitDialog != null) {
            this.mWaitDialog.cancel();
        }
        if (this.mReceiver != null) {
            unregisterReceiver(this.mReceiver);
        }
        this.mReceiver = null;
        this.mHandler.removeCallbacks(this.mCheckAgain);
        this.mActivity.finish();
    }

    @Override // android.app.Activity, android.view.KeyEvent.Callback
    public boolean onKeyDown(int keyCode, KeyEvent event) {
        if (keyCode == 4) {
            closeListeningDebuggerSocket();
            dismissDialog();
        }
        return super.onKeyDown(keyCode, event);
    }

    @Override // android.app.Activity
    public void onStop() {
        closeListeningDebuggerSocket();
        dismissDialog();
        super.onStop();
    }
}
