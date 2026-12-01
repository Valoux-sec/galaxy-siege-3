package com.adobe.air;

import android.R;
import android.app.AlertDialog;
import android.content.DialogInterface;
import android.content.res.Resources;
import android.database.Cursor;
import android.net.Uri;
import android.provider.MediaStore;
import android.util.SparseBooleanArray;
import android.view.KeyEvent;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.view.inputmethod.InputMethodManager;
import android.widget.BaseExpandableListAdapter;
import android.widget.Button;
import android.widget.CompoundButton;
import android.widget.EditText;
import android.widget.ExpandableListAdapter;
import android.widget.ExpandableListView;
import android.widget.LinearLayout;
import android.widget.RelativeLayout;
import android.widget.TextView;
import com.adobe.air.utils.Utils;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AIRExpandableFileChooser implements ExpandableListView.OnChildClickListener {
    private static final String FILEINFO = "FILEINFO";
    public static final String TAG = AIRExpandableFileChooser.class.toString();
    private static final String TYPE = "TYPE";
    private static final String USER_ACTION_CANCEL = "cancel";
    private static final String USER_ACTION_DONE = "done";
    private ExpandableListAdapter mAdapter;
    private boolean mAllowMultiple;
    private AndroidAlertDialog mFileChooserDialog;
    private FileChooserStub mFileChooserStub;
    private EditText mFileSaveName;
    private LayoutInflater mRuntimeInflater;
    private Resources mRuntimeResources;
    private boolean mSave;
    private String mSelection = new String();
    private View mMultipleFileSelectionView = null;
    private SparseBooleanArray mCheckedFiles = new SparseBooleanArray();
    private ArrayList<String> mFilenames = new ArrayList<>();
    private final String[] mFileProjection = {"_data", "_display_name"};
    private List<Map<String, String>> mGroupData = new ArrayList();
    private List<List<Map<String, FileInfo>>> mChildData = new ArrayList();

    private class FileInfo {
        public String mFileName;
        public String mFilePath;
        public FileChooserItem mParent = null;

        public FileInfo(String filename, String filepath) {
            this.mFileName = new String();
            this.mFilePath = new String();
            this.mFileName = filename;
            this.mFilePath = filepath;
        }
    }

    private class FileChooserItem extends LinearLayout {
        private CompoundButton mFileCheckBox;
        private TextView mFileNameView;
        private TextView mFilePathView;
        private int mListFlatPosition;
        private CompoundButton.OnCheckedChangeListener mListener;

        FileChooserItem(LayoutInflater inflater, Resources runtimeResources, ViewGroup parent, int groupPosition, int childPosition) {
            super(AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity());
            this.mListFlatPosition = -1;
            if (AIRExpandableFileChooser.this.mAllowMultiple) {
                View layoutView = Utils.GetLayoutView("expandable_multiple_chooser_row", runtimeResources, inflater);
                Resources layoutResources = layoutView.getResources();
                this.mFileNameView = (TextView) Utils.GetWidgetInViewByNameFromPackage("filename", layoutResources, layoutView);
                this.mFilePathView = (TextView) Utils.GetWidgetInViewByNameFromPackage("filepath", layoutResources, layoutView);
                this.mFileCheckBox = (CompoundButton) Utils.GetWidgetInViewByNameFromPackage("filecheck", layoutResources, layoutView);
                if (this.mFileNameView == null || this.mFilePathView == null || this.mFileCheckBox == null) {
                }
                this.mListFlatPosition = AIRExpandableFileChooser.this.expandableListPositionToFlatPosition(groupPosition, childPosition);
                this.mListener = new CompoundButton.OnCheckedChangeListener() { // from class: com.adobe.air.AIRExpandableFileChooser.FileChooserItem.1
                    @Override // android.widget.CompoundButton.OnCheckedChangeListener
                    public void onCheckedChanged(CompoundButton buttonView, boolean isChecked) {
                        if (FileChooserItem.this.mListFlatPosition >= 0) {
                            if (isChecked) {
                                AIRExpandableFileChooser.this.mCheckedFiles.put(FileChooserItem.this.mListFlatPosition, isChecked);
                            } else {
                                AIRExpandableFileChooser.this.mCheckedFiles.delete(FileChooserItem.this.mListFlatPosition);
                            }
                        }
                    }
                };
                addView(layoutView);
                return;
            }
            View layoutView2 = Utils.GetLayoutView("expandable_chooser_row", runtimeResources, inflater);
            Resources layoutResources2 = layoutView2.getResources();
            this.mFileNameView = (TextView) Utils.GetWidgetInViewByNameFromPackage("filename", layoutResources2, layoutView2);
            this.mFilePathView = (TextView) Utils.GetWidgetInViewByNameFromPackage("filepath", layoutResources2, layoutView2);
            if (this.mFileNameView == null || this.mFilePathView == null) {
            }
            addView(layoutView2);
        }

        public void bindToData(FileInfo info, int groupPosition, int childPosition) {
            this.mFileNameView.setText(info.mFileName);
            this.mFilePathView.setText(info.mFilePath);
            if (AIRExpandableFileChooser.this.mAllowMultiple) {
                this.mListFlatPosition = AIRExpandableFileChooser.this.expandableListPositionToFlatPosition(groupPosition, childPosition);
                this.mFileCheckBox.setOnCheckedChangeListener(null);
                this.mFileCheckBox.setChecked(AIRExpandableFileChooser.this.mCheckedFiles.get(this.mListFlatPosition));
                this.mFileCheckBox.setOnCheckedChangeListener(this.mListener);
                info.mParent = this;
            }
        }

        public void toggle() {
            if (AIRExpandableFileChooser.this.mAllowMultiple) {
                this.mListener.onCheckedChanged(this.mFileCheckBox, !this.mFileCheckBox.isChecked());
                this.mFileCheckBox.setOnCheckedChangeListener(null);
                this.mFileCheckBox.setChecked(AIRExpandableFileChooser.this.mCheckedFiles.get(this.mListFlatPosition));
                this.mFileCheckBox.setOnCheckedChangeListener(this.mListener);
            }
        }

        public void uncheck() {
            if (AIRExpandableFileChooser.this.mAllowMultiple) {
                this.mListener.onCheckedChanged(this.mFileCheckBox, false);
                this.mFileCheckBox.setOnCheckedChangeListener(null);
                this.mFileCheckBox.setChecked(false);
                this.mFileCheckBox.setOnCheckedChangeListener(this.mListener);
            }
        }
    }

    private class FileChooserExpandableListAdapter extends BaseExpandableListAdapter {
        private LayoutInflater mRuntimeInflater;
        private Resources mRuntimeResources;

        public FileChooserExpandableListAdapter(LayoutInflater runtimeInflater, Resources runtimeResources) {
            this.mRuntimeInflater = null;
            this.mRuntimeResources = null;
            this.mRuntimeInflater = runtimeInflater;
            this.mRuntimeResources = runtimeResources;
        }

        @Override // android.widget.ExpandableListAdapter
        public Object getChild(int groupPosition, int childPosition) {
            return ((List) AIRExpandableFileChooser.this.mChildData.get(groupPosition)).get(childPosition);
        }

        @Override // android.widget.ExpandableListAdapter
        public long getChildId(int groupPosition, int childPosition) {
            return childPosition;
        }

        @Override // android.widget.ExpandableListAdapter
        public View getChildView(int groupPosition, int childPosition, boolean isLastChild, View convertView, ViewGroup parent) {
            FileChooserItem item;
            if (convertView == null || !(convertView instanceof FileChooserItem)) {
                item = AIRExpandableFileChooser.this.new FileChooserItem(this.mRuntimeInflater, this.mRuntimeResources, parent, groupPosition, childPosition);
            } else {
                item = (FileChooserItem) convertView;
            }
            item.bindToData((FileInfo) ((Map) ((List) AIRExpandableFileChooser.this.mChildData.get(groupPosition)).get(childPosition)).get(AIRExpandableFileChooser.FILEINFO), groupPosition, childPosition);
            return item;
        }

        @Override // android.widget.ExpandableListAdapter
        public int getChildrenCount(int groupPosition) {
            return ((List) AIRExpandableFileChooser.this.mChildData.get(groupPosition)).size();
        }

        @Override // android.widget.ExpandableListAdapter
        public Object getGroup(int groupPosition) {
            return AIRExpandableFileChooser.this.mGroupData.get(groupPosition);
        }

        @Override // android.widget.ExpandableListAdapter
        public int getGroupCount() {
            return AIRExpandableFileChooser.this.mGroupData.size();
        }

        @Override // android.widget.ExpandableListAdapter
        public long getGroupId(int groupPosition) {
            return groupPosition;
        }

        @Override // android.widget.ExpandableListAdapter
        public View getGroupView(int groupPosition, boolean isExpanded, View convertView, ViewGroup parent) {
            View v;
            if (convertView == null) {
                v = this.mRuntimeInflater.inflate(R.layout.simple_expandable_list_item_1, parent, false);
            } else {
                v = convertView;
            }
            TextView view = (TextView) v.findViewById(R.id.text1);
            if (view != null) {
                view.setText((CharSequence) ((Map) AIRExpandableFileChooser.this.mGroupData.get(groupPosition)).get(AIRExpandableFileChooser.TYPE));
            }
            return v;
        }

        @Override // android.widget.ExpandableListAdapter
        public boolean isChildSelectable(int groupPosition, int childPosition) {
            return true;
        }

        @Override // android.widget.ExpandableListAdapter
        public boolean hasStableIds() {
            return true;
        }
    }

    public AIRExpandableFileChooser(ArrayList<String> filterList, boolean save, boolean allowMultiple, String defaultName, FileChooserStub chooserStub) {
        this.mAllowMultiple = false;
        this.mSave = false;
        this.mFileChooserDialog = null;
        this.mFileChooserStub = null;
        this.mRuntimeResources = null;
        this.mRuntimeInflater = null;
        this.mFileSaveName = null;
        this.mSave = save;
        this.mAllowMultiple = allowMultiple;
        this.mFileChooserStub = chooserStub;
        if (filterList == null) {
            filterList = new ArrayList<>();
            filterList.add("*");
        }
        int count = filterList.size();
        for (int i = 0; i < count; i++) {
            String filterSpec = filterList.get(i);
            if (filterSpec.startsWith("*")) {
                filterSpec = filterSpec.substring(1);
                if (filterSpec.length() == 0) {
                    break;
                }
            }
            if (this.mSelection.length() != 0) {
                this.mSelection += " OR ";
            }
            this.mSelection += "_display_name LIKE '%" + filterSpec + "'";
        }
        AndroidActivityWrapper activityWrapper = AndroidActivityWrapper.GetAndroidActivityWrapper();
        this.mFileChooserDialog = new AndroidAlertDialog(activityWrapper.getActivity());
        AlertDialog.Builder dialogBuilder = this.mFileChooserDialog.GetAlertDialogBuilder();
        dialogBuilder.setOnKeyListener(new DialogInterface.OnKeyListener() { // from class: com.adobe.air.AIRExpandableFileChooser.1
            @Override // android.content.DialogInterface.OnKeyListener
            public boolean onKey(DialogInterface arg0, int arg1, KeyEvent event) {
                if (event.getKeyCode() == 4) {
                    AIRExpandableFileChooser.this.mFileChooserStub.SetUserAction(AIRExpandableFileChooser.USER_ACTION_CANCEL);
                    return false;
                }
                return false;
            }
        });
        activityWrapper.getRuntimeContext();
        this.mRuntimeInflater = activityWrapper.getActivity().getLayoutInflater();
        this.mRuntimeResources = activityWrapper.getActivity().getResources();
        View layoutView = Utils.GetLayoutView("main", this.mRuntimeResources, this.mRuntimeInflater);
        dialogBuilder.setView(layoutView);
        Resources layoutResources = layoutView.getResources();
        ExpandableListView list = (ExpandableListView) Utils.GetWidgetInView("list", layoutResources, layoutView);
        list.setOnChildClickListener(this);
        list.setEmptyView(activityWrapper.getActivity().findViewById(R.id.empty));
        RelativeLayout fileSavePanel = (RelativeLayout) Utils.GetWidgetInViewByNameFromPackage("file_save_panel", layoutResources, layoutView);
        if (this.mSave) {
            dialogBuilder.setTitle(Utils.GetResourceString("file_download", this.mRuntimeResources));
            fileSavePanel.setVisibility(0);
            this.mFileSaveName = (EditText) Utils.GetWidgetInViewByNameFromPackage("file_save_name", layoutResources, layoutView);
            if (defaultName != null) {
                this.mFileSaveName.setText(Utils.GetExternalStorageDirectory() + "/" + defaultName);
            }
            this.mFileSaveName.setOnKeyListener(new View.OnKeyListener() { // from class: com.adobe.air.AIRExpandableFileChooser.2
                @Override // android.view.View.OnKeyListener
                public boolean onKey(View v, int keyCode, KeyEvent event) {
                    if (event.getAction() != 0 || keyCode != 66) {
                        return false;
                    }
                    String filename = AIRExpandableFileChooser.this.mFileSaveName.getText().toString();
                    if (filename.length() != 0) {
                        AIRExpandableFileChooser.this.mFilenames.clear();
                        AIRExpandableFileChooser.this.mFilenames.add(filename);
                        AIRExpandableFileChooser.this.mFileChooserStub.SetUserAction(AIRExpandableFileChooser.USER_ACTION_DONE);
                        AIRExpandableFileChooser.this.HideVirtualKeyboard(AIRExpandableFileChooser.this.mFileSaveName);
                        AIRExpandableFileChooser.this.mFileChooserDialog.dismiss();
                    }
                    return true;
                }
            });
            Button fileSaveButton = (Button) Utils.GetWidgetInViewByNameFromPackage("file_save_button", layoutResources, layoutView);
            fileSaveButton.setOnClickListener(new View.OnClickListener() { // from class: com.adobe.air.AIRExpandableFileChooser.3
                @Override // android.view.View.OnClickListener
                public void onClick(View view) {
                    String filename = AIRExpandableFileChooser.this.mFileSaveName.getText().toString();
                    if (filename.length() != 0) {
                        AIRExpandableFileChooser.this.mFilenames.clear();
                        AIRExpandableFileChooser.this.mFilenames.add(filename);
                        AIRExpandableFileChooser.this.mFileChooserStub.SetUserAction(AIRExpandableFileChooser.USER_ACTION_DONE);
                        AIRExpandableFileChooser.this.HideVirtualKeyboard(AIRExpandableFileChooser.this.mFileSaveName);
                        AIRExpandableFileChooser.this.mFileChooserDialog.dismiss();
                    }
                }
            });
        } else {
            dialogBuilder.setTitle(Utils.GetResourceString("file_upload", this.mRuntimeResources));
            fileSavePanel.setVisibility(8);
        }
        AddMediaSubtree(Utils.GetResourceString("audio_files", this.mRuntimeResources), MediaStore.Audio.Media.EXTERNAL_CONTENT_URI);
        AddMediaSubtree(Utils.GetResourceString("image_files", this.mRuntimeResources), MediaStore.Images.Media.EXTERNAL_CONTENT_URI);
        AddMediaSubtree(Utils.GetResourceString("video_files", this.mRuntimeResources), MediaStore.Video.Media.EXTERNAL_CONTENT_URI);
        if (!this.mGroupData.isEmpty()) {
            this.mAdapter = new FileChooserExpandableListAdapter(this.mRuntimeInflater, this.mRuntimeResources);
            list.setAdapter(this.mAdapter);
            list.setItemsCanFocus(true);
            TextView noFileTextView = (TextView) Utils.GetWidgetInViewByNameFromPackage("empty", layoutResources, layoutView);
            noFileTextView.setVisibility(8);
        } else {
            list.setVisibility(8);
        }
        if (this.mAllowMultiple) {
            createInvisibleMultipleFileSelectionView();
        }
    }

    @Override // android.widget.ExpandableListView.OnChildClickListener
    public boolean onChildClick(ExpandableListView parent, View view, int groupPosition, int childPosition, long id) {
        if (!(view instanceof FileChooserItem)) {
            return false;
        }
        FileChooserItem item = (FileChooserItem) view;
        if (!this.mAllowMultiple) {
            Map<String, FileInfo> child = (HashMap) this.mAdapter.getChild(groupPosition, childPosition);
            if (this.mSave) {
                this.mFileSaveName.setText(child.get(FILEINFO).mFilePath);
            } else {
                this.mFilenames.clear();
                this.mFilenames.add(child.get(FILEINFO).mFilePath);
                this.mFileChooserStub.SetUserAction(USER_ACTION_DONE);
                this.mFileChooserDialog.dismiss();
            }
        } else {
            item.toggle();
        }
        return true;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public int expandableListPositionToFlatPosition(int groupPosition, int childPosition) {
        if (groupPosition < 0 || groupPosition >= this.mChildData.size() || childPosition < 0 || childPosition >= this.mChildData.get(groupPosition).size()) {
            return -1;
        }
        int flatPosition = 0;
        for (int i = 0; i < groupPosition; i++) {
            flatPosition += this.mChildData.get(i).size();
        }
        return flatPosition + childPosition;
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void uncheckAll() {
        if (this.mAllowMultiple) {
            int numGroups = this.mGroupData.size();
            for (int i = 0; i < numGroups; i++) {
                int numChildren = this.mChildData.get(i).size();
                for (int j = 0; j < numChildren; j++) {
                    Map<String, FileInfo> child = (HashMap) this.mAdapter.getChild(i, j);
                    FileChooserItem item = child.get(FILEINFO).mParent;
                    if (item != null) {
                        item.uncheck();
                    }
                }
            }
        }
    }

    private void createInvisibleMultipleFileSelectionView() {
        AlertDialog.Builder dialogBuilder = this.mFileChooserDialog.GetAlertDialogBuilder();
        dialogBuilder.setPositiveButton(Utils.GetResourceString("button_ok", this.mRuntimeResources), new DialogInterface.OnClickListener() { // from class: com.adobe.air.AIRExpandableFileChooser.4
            @Override // android.content.DialogInterface.OnClickListener
            public void onClick(DialogInterface dialog, int whichButton) {
                AIRExpandableFileChooser.this.mFilenames.clear();
                int numGroups = AIRExpandableFileChooser.this.mGroupData.size();
                for (int i = 0; i < numGroups; i++) {
                    int numChildren = ((List) AIRExpandableFileChooser.this.mChildData.get(i)).size();
                    for (int j = 0; j < numChildren; j++) {
                        int flatPosition = AIRExpandableFileChooser.this.expandableListPositionToFlatPosition(i, j);
                        if (AIRExpandableFileChooser.this.mCheckedFiles.get(flatPosition)) {
                            Map<String, FileInfo> child = (HashMap) AIRExpandableFileChooser.this.mAdapter.getChild(i, j);
                            AIRExpandableFileChooser.this.mFilenames.add(child.get(AIRExpandableFileChooser.FILEINFO).mFilePath);
                        }
                    }
                }
                AIRExpandableFileChooser.this.mFileChooserStub.SetUserAction(AIRExpandableFileChooser.USER_ACTION_DONE);
            }
        });
        dialogBuilder.setNegativeButton(Utils.GetResourceString("button_cancel", this.mRuntimeResources), new DialogInterface.OnClickListener() { // from class: com.adobe.air.AIRExpandableFileChooser.5
            @Override // android.content.DialogInterface.OnClickListener
            public void onClick(DialogInterface dialog, int whichButton) {
                AIRExpandableFileChooser.this.uncheckAll();
                AIRExpandableFileChooser.this.mFileChooserStub.SetUserAction(AIRExpandableFileChooser.USER_ACTION_CANCEL);
            }
        });
    }

    private void AddMediaSubtree(String groupName, Uri groupUri) {
        Cursor childCursor = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity().managedQuery(groupUri, this.mFileProjection, this.mSelection.length() == 0 ? null : this.mSelection, null, null);
        List<Map<String, FileInfo>> children = new ArrayList<>();
        if (childCursor != null && childCursor.moveToFirst()) {
            Map<String, String> groupMap = new HashMap<>();
            groupMap.put(TYPE, groupName);
            this.mGroupData.add(groupMap);
            do {
                FileInfo info = new FileInfo(childCursor.getString(childCursor.getColumnIndex("_display_name")), childCursor.getString(childCursor.getColumnIndex("_data")));
                Map<String, FileInfo> curChildMap = new HashMap<>();
                children.add(curChildMap);
                curChildMap.put(FILEINFO, info);
            } while (childCursor.moveToNext());
            this.mChildData.add(children);
        }
    }

    /* JADX INFO: Access modifiers changed from: private */
    public void HideVirtualKeyboard(View view) {
        InputMethodManager imm = (InputMethodManager) view.getContext().getSystemService("input_method");
        if (imm != null) {
            imm.hideSoftInputFromWindow(view.getWindowToken(), 0);
        }
    }

    public AndroidAlertDialog GetDialog() {
        return this.mFileChooserDialog;
    }

    public ArrayList<String> GetFileNames() {
        return this.mFilenames;
    }
}
