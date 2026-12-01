package com.adobe.air;

import android.app.Activity;
import java.util.ArrayList;
import java.util.concurrent.locks.Condition;
import java.util.concurrent.locks.Lock;
import java.util.concurrent.locks.ReentrantLock;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class FileChooserStub {
    public static final String TAG = FileChooserStub.class.toString();
    private AIRExpandableFileChooser fileChooser;
    private ArrayList<String> m_filenames = null;
    private String m_userAction = null;
    private ArrayList<String> m_filterList = new ArrayList<>();
    private Lock m_lock = new ReentrantLock();
    private Condition m_condition = this.m_lock.newCondition();

    public void show(final String defaultPath, final boolean save, final boolean multipleSelection) {
        AndroidActivityWrapper act = AndroidActivityWrapper.GetAndroidActivityWrapper();
        Activity mainActivity = act.getActivity();
        if (mainActivity == null) {
            mainActivity = act.WaitForNewActivity();
        }
        mainActivity.runOnUiThread(new Runnable() { // from class: com.adobe.air.FileChooserStub.1
            @Override // java.lang.Runnable
            public void run() {
                FileChooserStub.this.fileChooser = new AIRExpandableFileChooser(FileChooserStub.this.m_filterList, save, multipleSelection, defaultPath, this);
                FileChooserStub.this.fileChooser.GetDialog().show();
            }
        });
        this.m_lock.lock();
        try {
            if (this.m_userAction == null) {
                this.m_condition.await();
            }
        } catch (InterruptedException e) {
        } finally {
            this.m_lock.unlock();
        }
        this.m_filenames = this.fileChooser.GetFileNames();
        if (this.m_filenames != null) {
            for (int i = 0; i < this.m_filenames.size(); i++) {
            }
        }
    }

    public void addFilter(String filterSpec) {
        this.m_filterList.add(filterSpec);
    }

    public void SetUserAction(String userAction) {
        this.m_lock.lock();
        this.m_userAction = userAction;
        this.m_condition.signal();
        this.m_lock.unlock();
    }

    public int getNumFilenames() {
        return this.m_filenames.size();
    }

    public String getFilename(int index) {
        if (index >= this.m_filenames.size()) {
            return null;
        }
        return this.m_filenames.get(index);
    }

    public boolean userCancelled() {
        return this.m_userAction == null || this.m_userAction.equals("cancel");
    }
}
