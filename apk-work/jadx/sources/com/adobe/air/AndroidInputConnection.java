package com.adobe.air;

import android.R;
import android.text.Editable;
import android.view.inputmethod.BaseInputConnection;
import android.view.inputmethod.ExtractedText;
import android.view.inputmethod.ExtractedTextRequest;
import android.view.inputmethod.InputMethodManager;
import com.adobe.air.utils.AIRLogger;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AndroidInputConnection extends BaseInputConnection {
    private static final String LOG_TAG = "AndroidInputConnection";
    private CharSequence mComposedText;
    private ExtractedTextRequest mExtractRequest;
    private ExtractedText mExtractedText;
    private final AIRWindowSurfaceView mWindowSurfaceView;

    private native String nativeGetTextAfterCursor(int i);

    private native String nativeGetTextBeforeCursor(int i);

    private native int nativeGetTextBoxMaxChars();

    private native void nativeSetSelection(int i, int i2);

    public AndroidInputConnection(AIRWindowSurfaceView view) {
        super(view, true);
        this.mExtractRequest = null;
        this.mComposedText = null;
        this.mExtractedText = null;
        this.mWindowSurfaceView = view;
    }

    @Override // android.view.inputmethod.BaseInputConnection, android.view.inputmethod.InputConnection
    public boolean deleteSurroundingText(int left, int right) {
        for (int move = 0; move < right; move++) {
            AIRLogger.d(LOG_TAG, "[JP] deleteSurroundingText ");
            this.mWindowSurfaceView.nativeOnKeyListener(0, 22, 0, false, false, false);
            this.mWindowSurfaceView.nativeOnKeyListener(1, 22, 0, false, false, false);
        }
        int total = right + left;
        for (int move2 = 0; move2 < total; move2++) {
            AIRLogger.d(LOG_TAG, "[JP] deleteSurroundingText 2 ");
            this.mWindowSurfaceView.nativeOnKeyListener(0, 67, 0, false, false, false);
            this.mWindowSurfaceView.nativeOnKeyListener(1, 67, 0, false, false, false);
        }
        return true;
    }

    @Override // android.view.inputmethod.BaseInputConnection, android.view.inputmethod.InputConnection
    public CharSequence getTextAfterCursor(int n, int flags) {
        return nativeGetTextAfterCursor(n);
    }

    @Override // android.view.inputmethod.BaseInputConnection, android.view.inputmethod.InputConnection
    public CharSequence getTextBeforeCursor(int n, int flags) {
        return nativeGetTextBeforeCursor(n);
    }

    @Override // android.view.inputmethod.BaseInputConnection, android.view.inputmethod.InputConnection
    public ExtractedText getExtractedText(ExtractedTextRequest request, int flags) {
        this.mWindowSurfaceView.setInputConnection(this);
        ExtractedText outText = this.mWindowSurfaceView.nativeGetTextContent();
        if (outText == null || outText.text == null) {
            return null;
        }
        outText.partialEndOffset = -1;
        outText.partialStartOffset = -1;
        if ((flags & 1) != 0) {
            outText.startOffset = 0;
            this.mExtractedText = outText;
            this.mExtractRequest = request;
            this.mWindowSurfaceView.nativeShowOriginalRect();
            return outText;
        }
        return outText;
    }

    @Override // android.view.inputmethod.BaseInputConnection
    public Editable getEditable() {
        return null;
    }

    @Override // android.view.inputmethod.BaseInputConnection, android.view.inputmethod.InputConnection
    public boolean performEditorAction(int editorAction) {
        if (editorAction != 6) {
            return false;
        }
        this.mWindowSurfaceView.showSoftKeyboard(false);
        this.mWindowSurfaceView.nativeDispatchUserTriggeredSkDeactivateEvent();
        return true;
    }

    @Override // android.view.inputmethod.BaseInputConnection, android.view.inputmethod.InputConnection
    public boolean performContextMenuAction(int id) {
        int id2;
        switch (id) {
            case R.id.selectAll:
                id2 = 0;
                break;
            case R.id.cut:
                if (this.mWindowSurfaceView.nativeIsTextSelected()) {
                    id2 = 1;
                } else {
                    id2 = 2;
                }
                break;
            case R.id.copy:
                if (this.mWindowSurfaceView.nativeIsTextSelected()) {
                    id2 = 3;
                } else {
                    id2 = 4;
                }
                break;
            case R.id.paste:
                id2 = 5;
                break;
            case R.id.copyUrl:
            case R.id.inputExtractEditText:
            case R.id.keyboardView:
            case R.id.closeButton:
            default:
                return false;
            case R.id.switchInputMethod:
                id2 = 6;
                break;
            case R.id.startSelectingText:
                id2 = 7;
                break;
            case R.id.stopSelectingText:
                id2 = 8;
                break;
        }
        return this.mWindowSurfaceView.onTextBoxContextMenuItem(id2);
    }

    @Override // android.view.inputmethod.BaseInputConnection, android.view.inputmethod.InputConnection
    public boolean setComposingRegion(int start, int end) {
        if (start > end) {
            start = end;
            end = start;
        }
        ExtractedText outText = this.mWindowSurfaceView.nativeGetTextContent();
        if (end <= outText.text.length() && start >= 0) {
            this.mComposedText = outText.text.subSequence(start, end);
            return true;
        }
        String lastWord = outText.text.toString();
        this.mComposedText = lastWord.substring(lastWord.lastIndexOf(32) + 1);
        return true;
    }

    @Override // android.view.inputmethod.BaseInputConnection, android.view.inputmethod.InputConnection
    public boolean setComposingText(CharSequence text, int cursorPos) {
        int maxCharLength = nativeGetTextBoxMaxChars();
        if (maxCharLength != 0 && text.length() > 0) {
            ExtractedText outText = this.mWindowSurfaceView.nativeGetTextContent();
            int allowedExpansion = ((maxCharLength - outText.text.length()) + outText.selectionEnd) - outText.selectionStart;
            int len = 0;
            if (this.mComposedText != null) {
                len = this.mComposedText.length();
            }
            int min = Math.min(len + allowedExpansion, text.length());
            if (min > 0) {
                text = text.subSequence(0, min);
            } else {
                text = null;
            }
        }
        if (text != null) {
            AIRLogger.d(LOG_TAG, "[JP] setComposingText " + ((Object) text));
            writeText(text);
            this.mComposedText = text;
            if (cursorPos <= 0) {
                int loop = text.length() + Math.abs(cursorPos);
                for (int i = 0; i < loop; i++) {
                    AIRLogger.d(LOG_TAG, "[JP] setComposingText " + ((Object) text));
                    this.mWindowSurfaceView.nativeOnKeyListener(0, 21, 0, false, false, false);
                    this.mWindowSurfaceView.nativeOnKeyListener(1, 21, 0, false, false, false);
                }
                return true;
            }
            if (cursorPos > 1) {
                int loop2 = cursorPos - 1;
                for (int i2 = 0; i2 < loop2; i2++) {
                    AIRLogger.d(LOG_TAG, "[JP] setComposingText 2 " + ((Object) text));
                    this.mWindowSurfaceView.nativeOnKeyListener(0, 22, 0, false, false, false);
                    this.mWindowSurfaceView.nativeOnKeyListener(1, 22, 0, false, false, false);
                }
                return true;
            }
            return true;
        }
        return true;
    }

    @Override // android.view.inputmethod.BaseInputConnection, android.view.inputmethod.InputConnection
    public boolean finishComposingText() {
        this.mComposedText = null;
        if (this.mWindowSurfaceView.getIsFullScreen() && !this.mWindowSurfaceView.IsSurfaceChangedForSoftKeyboard()) {
            this.mWindowSurfaceView.nativeShowOriginalRect();
            return true;
        }
        return true;
    }

    @Override // android.view.inputmethod.BaseInputConnection, android.view.inputmethod.InputConnection
    public boolean setSelection(int st, int en) {
        nativeSetSelection(st, en);
        return true;
    }

    @Override // android.view.inputmethod.BaseInputConnection, android.view.inputmethod.InputConnection
    public boolean commitText(CharSequence text, int newCursorPosition) {
        AIRLogger.d(LOG_TAG, "[JP] setComposingText " + ((Object) text));
        writeText(text);
        this.mComposedText = null;
        return true;
    }

    private void writeText(CharSequence text) {
        int textLength = text.length();
        int offset = 0;
        if (this.mComposedText != null) {
            int cLength = this.mComposedText.length();
            int min = Math.min(textLength, cLength);
            while (offset < min && text.charAt(offset) == this.mComposedText.charAt(offset)) {
                offset++;
            }
            for (int i = offset; i < cLength; i++) {
                AIRLogger.d(LOG_TAG, "[JP] writeText " + ((Object) text));
                this.mWindowSurfaceView.nativeOnKeyListener(0, 67, 0, false, false, false);
                this.mWindowSurfaceView.nativeOnKeyListener(1, 67, 0, false, false, false);
            }
        }
        while (offset < textLength) {
            AIRLogger.d(LOG_TAG, "[JP] writeText 2 " + ((Object) text));
            this.mWindowSurfaceView.nativeOnKeyListener(0, 0, text.charAt(offset), false, false, false);
            this.mWindowSurfaceView.nativeOnKeyListener(1, 0, text.charAt(offset), false, false, false);
            offset++;
        }
        updateIMEText();
    }

    public void updateIMEText() {
        InputMethodManager imm;
        if (this.mExtractRequest != null && (imm = this.mWindowSurfaceView.getInputMethodManager()) != null && imm.isActive(this.mWindowSurfaceView)) {
            ExtractedText outText = this.mWindowSurfaceView.nativeGetTextContent();
            boolean textMatched = outText.text.toString().equals(this.mExtractedText.text.toString());
            if (!textMatched || outText.selectionStart != this.mExtractedText.selectionStart || outText.selectionEnd != this.mExtractedText.selectionEnd || outText.flags != this.mExtractedText.flags) {
                outText.startOffset = 0;
                if (textMatched) {
                    outText.partialStartOffset = 0;
                    outText.partialEndOffset = 0;
                    outText.text = "";
                    this.mExtractedText.flags = outText.flags;
                    this.mExtractedText.selectionStart = outText.selectionStart;
                    this.mExtractedText.selectionEnd = outText.selectionEnd;
                } else {
                    outText.partialStartOffset = -1;
                    outText.partialEndOffset = -1;
                    this.mExtractedText = outText;
                }
                imm.updateExtractedText(this.mWindowSurfaceView, this.mExtractRequest.token, outText);
            }
        }
    }

    public void Reset() {
        this.mComposedText = null;
        this.mExtractRequest = null;
        this.mExtractedText = null;
    }
}
