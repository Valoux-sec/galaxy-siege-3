package com.adobe.air;

import android.app.Activity;
import android.app.Application;
import android.content.ActivityNotFoundException;
import android.content.ContentResolver;
import android.content.ContentUris;
import android.content.ContentValues;
import android.content.Intent;
import android.database.Cursor;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Matrix;
import android.media.ExifInterface;
import android.media.MediaScannerConnection;
import android.net.Uri;
import android.provider.MediaStore;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.OutputStream;
import java.util.Date;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AndroidMediaManager {
    public static final int ERROR_ACTIVITY_DESTROYED = 2;
    public static final int ERROR_IMAGE_PICKER_NOT_FOUND = 1;
    private static long MediaManagerObjectPointer = 0;
    private static final String PHONE_STORAGE = "phoneStorage";
    private boolean mCallbacksRegistered = false;
    private AndroidActivityWrapper.ActivityResultCallback mActivityResultCB = null;

    public native void useImagePickerData(long j, boolean z, boolean z2, String str, String str2, String str3);

    public native void useStreamData(long j, boolean z, boolean z2, String str);

    public AndroidMediaManager() {
        MediaManagerObjectPointer = 0L;
    }

    public void registerCallbacks() {
        doCallbackRegistration(true);
    }

    public void unregisterCallbacks() {
        doCallbackRegistration(false);
    }

    private void doCallbackRegistration(boolean register) {
        this.mCallbacksRegistered = register;
        if (register) {
            if (this.mActivityResultCB == null) {
                this.mActivityResultCB = new AndroidActivityWrapper.ActivityResultCallback() { // from class: com.adobe.air.AndroidMediaManager.1
                    @Override // com.adobe.air.AndroidActivityWrapper.ActivityResultCallback
                    public void onActivityResult(int requestCode, int resultCode, Intent data) {
                        if (requestCode == 2 && AndroidMediaManager.MediaManagerObjectPointer != 0 && AndroidMediaManager.this.mCallbacksRegistered) {
                            AndroidMediaManager.this.onBrowseImageResult(resultCode, data, AndroidActivityWrapper.GetAndroidActivityWrapper().getActivity());
                            AndroidMediaManager.this.unregisterCallbacks();
                        }
                    }
                };
            }
            AndroidActivityWrapper.GetAndroidActivityWrapper().addActivityResultListener(this.mActivityResultCB);
        } else if (this.mActivityResultCB != null) {
            AndroidActivityWrapper.GetAndroidActivityWrapper().removeActivityResultListener(this.mActivityResultCB);
            this.mActivityResultCB = null;
        }
    }

    public static boolean AddImage(Application app, Bitmap bm, boolean ignoreAlpha) {
        String str;
        if (app == null) {
            return false;
        }
        ContentResolver cr = app.getContentResolver();
        try {
            str = MediaStore.Images.Media.insertImage(cr, bm, (String) null, (String) null);
        } catch (Exception e) {
            str = null;
        }
        if (str == null) {
            str = SaveImage(PHONE_STORAGE, cr, bm, ignoreAlpha);
        }
        if (str == null) {
            return false;
        }
        try {
            String[] proj = {"_data"};
            Cursor cursor = cr.query(Uri.parse(str), proj, null, null, null);
            if (cursor != null) {
                int nativePath_index = cursor.getColumnIndexOrThrow("_data");
                cursor.moveToFirst();
                String[] paths = {cursor.getString(nativePath_index)};
                MediaScannerConnection.scanFile(AndroidActivityWrapper.GetAndroidActivityWrapper().getDefaultContext(), paths, null, null);
            }
        } catch (Exception e2) {
        }
        return true;
    }

    private static String SaveImage(String volumeName, ContentResolver cr, Bitmap bm, boolean ignoreAlpha) {
        Uri url = null;
        try {
            ContentValues values = new ContentValues();
            if (ignoreAlpha) {
                values.put("mime_type", "image/jpeg");
            } else {
                values.put("mime_type", "image/png");
            }
            Date date = new Date();
            values.put("datetaken", Long.valueOf(date.getTime()));
            values.put("date_added", Long.valueOf(date.getTime() / 1000));
            url = cr.insert(MediaStore.Images.Media.getContentUri(volumeName), values);
            if (url != null) {
                OutputStream imageOut = cr.openOutputStream(url);
                try {
                    try {
                        bm.compress(Bitmap.CompressFormat.JPEG, 90, imageOut);
                        long id = ContentUris.parseId(url);
                        Bitmap miniThumb = SaveThumbnail(volumeName, cr, bm, id, 320.0f, 240.0f, 1);
                        SaveThumbnail(volumeName, cr, miniThumb, id, 50.0f, 50.0f, 3);
                        imageOut.close();
                    } catch (Exception e) {
                        if (url != null) {
                            cr.delete(url, null, null);
                            url = null;
                        }
                        imageOut.close();
                    }
                } catch (Throwable th) {
                    imageOut.close();
                    throw th;
                }
            }
        } catch (Exception e2) {
            if (url != null) {
                cr.delete(url, null, null);
                url = null;
            }
        }
        if (url == null) {
            return null;
        }
        String retval = url.toString();
        return retval;
    }

    private static final Bitmap SaveThumbnail(String volumeName, ContentResolver cr, Bitmap source, long id, float width, float height, int kind) {
        if (source == null) {
            return null;
        }
        Matrix matrix = new Matrix();
        try {
            float scaleX = width / source.getWidth();
            float scaleY = height / source.getHeight();
            matrix.setScale(scaleX, scaleY);
            Bitmap thumb = Bitmap.createBitmap(source, 0, 0, source.getWidth(), source.getHeight(), matrix, true);
            ContentValues values = new ContentValues(4);
            values.put("kind", Integer.valueOf(kind));
            values.put("image_id", Integer.valueOf((int) id));
            values.put("height", Integer.valueOf(thumb.getHeight()));
            values.put("width", Integer.valueOf(thumb.getWidth()));
            Uri url = null;
            try {
                url = cr.insert(MediaStore.Images.Thumbnails.getContentUri(volumeName), values);
                if (url != null) {
                    OutputStream thumbOut = cr.openOutputStream(url);
                    thumb.compress(Bitmap.CompressFormat.JPEG, 100, thumbOut);
                    thumbOut.close();
                }
            } catch (Exception e) {
                if (url != null) {
                    cr.delete(url, null, null);
                    url = null;
                }
            }
            if (url == null) {
                return null;
            }
            return thumb;
        } catch (Exception e2) {
            return null;
        }
    }

    public int BrowseImage(long platformMediaManagerOperationObject) {
        int errorCode = 0;
        try {
            AndroidActivityWrapper act = AndroidActivityWrapper.GetAndroidActivityWrapper();
            Intent galleryIntent = new Intent();
            galleryIntent.setType("image/*");
            galleryIntent.setAction("android.intent.action.PICK");
            if (act.getActivity() != null) {
                act.getActivity().startActivityForResult(Intent.createChooser(galleryIntent, ""), 2);
            } else {
                errorCode = 2;
            }
        } catch (ActivityNotFoundException e) {
            errorCode = 1;
        }
        if (errorCode == 0) {
            registerCallbacks();
            MediaManagerObjectPointer = platformMediaManagerOperationObject;
        }
        return errorCode;
    }

    public void onBrowseImageResult(int resultCode, Intent data, Activity act) {
        if (resultCode == 0) {
            useImagePickerData(MediaManagerObjectPointer, false, true, "", "", "");
            return;
        }
        if (resultCode == -1) {
            try {
                String[] proj = {"_data", "mime_type", "_display_name"};
                Cursor cursor = act.managedQuery(data.getData(), proj, null, null, null);
                if (cursor == null) {
                    useImagePickerData(MediaManagerObjectPointer, false, false, "", "", "");
                } else {
                    int nativePath_index = cursor.getColumnIndexOrThrow("_data");
                    int mediaName_index = cursor.getColumnIndexOrThrow("_display_name");
                    cursor.moveToFirst();
                    String nativePath = cursor.getString(nativePath_index);
                    String mediaType = new String("image");
                    String mediaName = cursor.getString(mediaName_index);
                    if (nativePath == null || nativePath.startsWith("http")) {
                        useStreamData(MediaManagerObjectPointer, true, true, data.getDataString());
                    } else {
                        Bitmap myBitmap = BitmapFactory.decodeFile(nativePath);
                        ExifInterface ei = null;
                        try {
                            ExifInterface ei2 = new ExifInterface(nativePath);
                            ei = ei2;
                        } catch (IOException e) {
                        }
                        int orientation = ei.getAttributeInt("Orientation", 1);
                        switch (orientation) {
                            case 3:
                                myBitmap = rotateImage(myBitmap, 180);
                                break;
                            case 6:
                                myBitmap = rotateImage(myBitmap, 90);
                                break;
                            case 8:
                                myBitmap = rotateImage(myBitmap, 270);
                                break;
                        }
                        if (orientation != 1) {
                            File file = new File(nativePath);
                            try {
                                FileOutputStream out = new FileOutputStream(file);
                                if (myBitmap != null) {
                                    try {
                                        myBitmap.compress(Bitmap.CompressFormat.JPEG, 100, out);
                                    } catch (Exception e2) {
                                    }
                                }
                                out.flush();
                                out.close();
                            } catch (Exception e3) {
                            }
                        }
                        useImagePickerData(MediaManagerObjectPointer, true, true, nativePath, mediaType, mediaName);
                    }
                }
            } catch (IllegalArgumentException e4) {
                useImagePickerData(MediaManagerObjectPointer, false, false, "", "", "");
            } catch (Exception e5) {
                useImagePickerData(MediaManagerObjectPointer, false, false, "", "", "");
            }
        }
    }

    private static Bitmap rotateImage(Bitmap img, int degree) {
        Matrix matrix = new Matrix();
        matrix.postRotate(degree);
        Bitmap rotatedImg = Bitmap.createBitmap(img, 0, 0, img.getWidth(), img.getHeight(), matrix, true);
        img.recycle();
        return rotatedImg;
    }
}
