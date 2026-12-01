package com.adobe.air;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.ContentValues;
import android.content.Intent;
import android.database.Cursor;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Matrix;
import android.media.ExifInterface;
import android.media.MediaScannerConnection;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.provider.MediaStore;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.OutputStream;
import java.text.SimpleDateFormat;
import java.util.Date;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public final class CameraUI implements AndroidActivityWrapper.ActivityResultCallback {
    public static final int ERROR_ACTIVITY_DESTROYED = 4;
    public static final int ERROR_CAMERA_BUSY = 1;
    public static final int ERROR_CAMERA_ERROR = 2;
    public static final int ERROR_CAMERA_UNAVAILABLE = 3;
    private static final String LOG_TAG = "CameraUI";
    private static final String PHONE_STORAGE = "phoneStorage";
    public static final int REQUESTED_MEDIA_TYPE_IMAGE = 1;
    public static final int REQUESTED_MEDIA_TYPE_INVALID = 0;
    public static final int REQUESTED_MEDIA_TYPE_VIDEO = 2;
    private static String sCameraRollPath = null;
    private static CameraUI sCameraUI = null;
    private long mLastClientId = 0;
    private boolean mCameraBusy = false;
    private String mImagePath = null;

    private native void nativeOnCameraCancel(long j);

    private native void nativeOnCameraError(long j, int i);

    private native void nativeOnCameraResult(long j, String str, String str2, String str3);

    private void onCameraError(int cameraErrorId) {
        if (this.mLastClientId != 0) {
            nativeOnCameraError(this.mLastClientId, cameraErrorId);
            this.mLastClientId = 0L;
        }
    }

    private void onCameraCancel() {
        if (this.mLastClientId != 0) {
            nativeOnCameraCancel(this.mLastClientId);
            this.mLastClientId = 0L;
        }
    }

    private void onCameraResult(String mediaUri, String mediaType, String mediaName) {
        if (this.mLastClientId != 0) {
            nativeOnCameraResult(this.mLastClientId, mediaUri, mediaType, mediaName);
            this.mLastClientId = 0L;
        }
    }

    private CameraUI() {
    }

    public static synchronized CameraUI getCameraUI() {
        if (sCameraUI == null) {
            sCameraUI = new CameraUI();
            AndroidActivityWrapper.GetAndroidActivityWrapper().addActivityResultListener(sCameraUI);
        }
        return sCameraUI;
    }

    public Object clone() throws CloneNotSupportedException {
        throw new CloneNotSupportedException();
    }

    public void unregisterCallbacks(long clientId) {
        if (this.mLastClientId == clientId) {
            this.mLastClientId = 0L;
        }
    }

    private String toMediaType(String mimeType) {
        if (mimeType == null) {
            return null;
        }
        if (mimeType.startsWith("image/")) {
            String mediaType = new String("image");
            return mediaType;
        }
        if (!mimeType.startsWith("video/")) {
            return null;
        }
        String mediaType2 = new String("video");
        return mediaType2;
    }

    private File getFileFromUri(Uri uri, Activity activity) {
        String[] proj = {"_data"};
        Cursor cursor = getCursorFromUri(uri, activity, proj);
        if (cursor == null) {
            return null;
        }
        try {
            int nativePath_index = cursor.getColumnIndexOrThrow("_data");
            String nativePath = cursor.getString(nativePath_index);
            File f = new File(nativePath);
            return f;
        } catch (IllegalArgumentException e) {
            return null;
        } finally {
            cursor.close();
        }
    }

    private Cursor getCursorFromUri(Uri uri, Activity activity, String[] cursorProj) {
        boolean z = true;
        Cursor cursor = null;
        try {
            cursor = activity.getContentResolver().query(uri, cursorProj, null, null, null);
            if (cursor.moveToFirst()) {
            }
            cursor.close();
            return null;
        } finally {
            if ((cursor != null) & (cursor.moveToFirst() ? false : true)) {
                cursor.close();
            }
        }
    }

    private void processImageSuccessResult() {
        String mediaType = new String("image");
        File f = new File(this.mImagePath);
        String mediaName = f.getName();
        String[] path = {this.mImagePath};
        ExifInterface exif = null;
        try {
            ExifInterface exif2 = new ExifInterface(this.mImagePath);
            exif = exif2;
        } catch (IOException e) {
            e.printStackTrace();
        }
        String orientation = exif.getAttribute("Orientation");
        Bitmap bmap = rotateBitmap(BitmapFactory.decodeFile(this.mImagePath), Integer.parseInt(orientation));
        try {
            OutputStream outStream = new FileOutputStream(f);
            if (bmap != null) {
                try {
                    bmap.compress(Bitmap.CompressFormat.JPEG, 100, outStream);
                } catch (Exception e2) {
                    e = e2;
                    e.printStackTrace();
                }
            }
            outStream.flush();
            outStream.close();
        } catch (Exception e3) {
            e = e3;
        }
        MediaScannerConnection.scanFile(AndroidActivityWrapper.GetAndroidActivityWrapper().getDefaultContext(), path, null, null);
        onCameraResult(this.mImagePath, mediaType, mediaName);
    }

    public Bitmap rotateBitmap(Bitmap bitmap, int orientation) {
        Matrix matrix = new Matrix();
        switch (orientation) {
            case 1:
            default:
                return bitmap;
            case 2:
                matrix.setScale(-1.0f, 1.0f);
                break;
            case 3:
                matrix.setRotate(180.0f);
                break;
            case 4:
                matrix.setRotate(180.0f);
                matrix.postScale(-1.0f, 1.0f);
                break;
            case 5:
                matrix.setRotate(90.0f);
                matrix.postScale(-1.0f, 1.0f);
                break;
            case 6:
                matrix.setRotate(90.0f);
                break;
            case 7:
                matrix.setRotate(-90.0f);
                matrix.postScale(-1.0f, 1.0f);
                break;
            case 8:
                matrix.setRotate(-90.0f);
                break;
        }
        try {
            Bitmap bmRotated = Bitmap.createBitmap(bitmap, 0, 0, bitmap.getWidth(), bitmap.getHeight(), matrix, true);
            bitmap.recycle();
            return bmRotated;
        } catch (OutOfMemoryError e) {
            e.printStackTrace();
            return null;
        }
    }

    private void processVideoSuccessResult(Intent data) {
        String nativePath = null;
        String mediaName = null;
        String mediaType = null;
        String[] proj = {"_data", "mime_type", "_display_name"};
        Cursor cursor = getCursorFromUri(data.getData(), AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity(), proj);
        if (cursor != null) {
            try {
                int nativePath_index = cursor.getColumnIndexOrThrow("_data");
                int mimeType_index = cursor.getColumnIndexOrThrow("mime_type");
                int mediaName_index = cursor.getColumnIndexOrThrow("_display_name");
                nativePath = cursor.getString(nativePath_index);
                if (nativePath != null) {
                    String mimeType = cursor.getString(mimeType_index);
                    mediaType = toMediaType(mimeType);
                    if (mediaType == null) {
                        mediaType = new String("video");
                    }
                    mediaName = cursor.getString(mediaName_index);
                    if (mediaName == null) {
                        mediaName = new String("");
                    }
                }
            } catch (IllegalArgumentException e) {
            } finally {
                cursor.close();
            }
        }
        if ((mediaType != null && mediaType.equals("image")) || mediaType.equals("video")) {
            onCameraResult(nativePath, mediaType, mediaName);
        } else {
            onCameraError(2);
        }
    }

    @Override // com.adobe.air.AndroidActivityWrapper.ActivityResultCallback
    public void onActivityResult(int requestCode, int resultCode, Intent data) {
        if (requestCode == 3 || requestCode == 4) {
            this.mCameraBusy = false;
            if (this.mLastClientId != 0) {
                switch (resultCode) {
                    case -1:
                        if (requestCode == 3) {
                            if (this.mImagePath != null) {
                                processImageSuccessResult();
                                this.mImagePath = null;
                            } else {
                                onCameraCancel();
                            }
                        } else if (requestCode == 4) {
                            processVideoSuccessResult(data);
                        }
                        break;
                    case 0:
                        if (this.mImagePath != null) {
                            this.mImagePath = null;
                        }
                        onCameraCancel();
                        break;
                    default:
                        if (this.mImagePath != null) {
                            this.mImagePath = null;
                        }
                        onCameraError(2);
                        break;
                }
            }
        }
    }

    public void launch(long clientId, int requestedMediaType) {
        int cameraResult;
        if (clientId != 0) {
            if (this.mCameraBusy) {
                nativeOnCameraError(clientId, 1);
                return;
            }
            if (this.mLastClientId != 0) {
                onCameraError(1);
            }
            this.mLastClientId = clientId;
            this.mCameraBusy = true;
            switch (requestedMediaType) {
                case 1:
                    cameraResult = stillPictureWork();
                    break;
                case 2:
                    cameraResult = videoCaptureWork();
                    break;
                default:
                    cameraResult = 3;
                    break;
            }
            if (cameraResult != 0) {
                this.mCameraBusy = false;
                onCameraError(cameraResult);
            }
        }
    }

    private int videoCaptureWork() {
        try {
            Activity activity = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity();
            if (activity == null) {
                return 4;
            }
            Intent intent = new Intent("android.media.action.VIDEO_CAPTURE");
            intent.putExtra("android.intent.extra.videoQuality", 0);
            activity.startActivityForResult(intent, 4);
            return 0;
        } catch (ActivityNotFoundException e) {
            return 3;
        }
    }

    private String getCameraRollDirectory(Activity activity) {
        if (sCameraRollPath != null) {
            return sCameraRollPath;
        }
        Uri uriInsert = null;
        if (0 == 0) {
            try {
                uriInsert = activity.getContentResolver().insert(MediaStore.Images.Media.INTERNAL_CONTENT_URI, new ContentValues());
            } catch (Exception e) {
            }
        }
        if (uriInsert == null) {
            try {
                uriInsert = activity.getContentResolver().insert(MediaStore.Images.Media.getContentUri(PHONE_STORAGE), new ContentValues());
            } catch (Exception e2) {
            }
        }
        if (uriInsert != null) {
            try {
                sCameraRollPath = getFileFromUri(uriInsert, activity).getParent();
            } catch (ActivityNotFoundException e3) {
            } catch (NullPointerException e4) {
            } finally {
                activity.getContentResolver().delete(uriInsert, null, null);
            }
        } else {
            File externalStoragePublicDirectory = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES);
            if (externalStoragePublicDirectory.exists()) {
                sCameraRollPath = externalStoragePublicDirectory.toString();
            }
        }
        return sCameraRollPath;
    }

    private int stillPictureWork() {
        File checkFile;
        int rv = 0;
        Activity activity = AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity();
        if (activity == null) {
            return 4;
        }
        if ((AndroidActivityWrapper.GetAndroidActivityWrapper().GetTargetSdkVersion() < 23 || Build.VERSION.SDK_INT < 23) && getCameraRollDirectory(activity) == null) {
            return 2;
        }
        SimpleDateFormat fileNameConvention = new SimpleDateFormat("'IMG'_yyyyMMdd_HHmmss");
        String fileName = fileNameConvention.format(new Date(System.currentTimeMillis()));
        String checkPath = null;
        if (AndroidActivityWrapper.GetAndroidActivityWrapper().GetTargetSdkVersion() >= 23 && Build.VERSION.SDK_INT >= 23) {
            File storageDir = new File(activity.getCacheDir(), "Pictures");
            if (!storageDir.exists()) {
                storageDir.mkdirs();
            }
            try {
                checkFile = File.createTempFile(fileName, ".jpg", storageDir);
                checkPath = checkFile.getAbsolutePath();
            } catch (IOException e) {
                checkFile = null;
            }
        } else {
            checkPath = getCameraRollDirectory(activity) + "/" + fileName + ".jpg";
            checkFile = new File(checkPath);
            if (checkFile.exists()) {
                checkFile = null;
            }
        }
        if (checkFile == null) {
            return 2;
        }
        try {
            Intent intent = new Intent("android.media.action.IMAGE_CAPTURE");
            if (AndroidActivityWrapper.GetAndroidActivityWrapper().GetTargetSdkVersion() >= 23 && Build.VERSION.SDK_INT >= 23) {
                Uri photoURI = null;
                try {
                    photoURI = CameraUIProvider.getUriForFile(activity, activity.getPackageName() + ".provider", checkFile);
                } catch (Exception e2) {
                    e2.printStackTrace();
                }
                intent.putExtra("output", photoURI);
                intent.setFlags(2);
            } else {
                intent.putExtra("output", Uri.fromFile(checkFile));
            }
            activity.startActivityForResult(intent, 3);
        } catch (ActivityNotFoundException e3) {
            rv = 3;
            checkPath = null;
        } catch (NullPointerException e4) {
            rv = 2;
            checkPath = null;
        }
        this.mImagePath = checkPath;
        return rv;
    }
}
