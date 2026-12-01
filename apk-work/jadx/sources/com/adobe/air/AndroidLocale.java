package com.adobe.air;

import java.util.Locale;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AndroidLocale {
    private static final String ANDROID_LOCALE_TAG = "AndroidLocale";
    private static final String LANG_ENGLISH = "en";
    private static final int MAX_LOCALE_NAME_SIZE = 10;

    public enum STRING_ID {
        IDA_CONTEXT_MENU_TITLE_STRING,
        IDA_CUT_ALL_STRING,
        IDA_CUT_STRING,
        IDA_PASTE_STRING,
        IDA_COPY_ALL_STRING,
        IDA_COPY_STRING,
        IDA_INPUT_METHOD_STRING,
        IDA_UPDATE,
        IDA_CANCEL,
        IDA_RUNTIME_UPDATE_MESSAGE,
        IDA_OK,
        IDA_DEBUGGER_ENTERIP_MESSAGE,
        IDA_DEBUGGER_ERROR_MESSAGE,
        IDA_CONTINUE,
        IDA_DEBUGGER_LISTEN_ERROR_TITLE,
        IDA_DEBUGGER_LISTEN_ERROR_MESSAGE,
        IDA_SELECT_TEXT,
        IDA_STOP_SELECTING_TEXT,
        IDA_SELECT_ALL
    }

    private static native String getLocalString(int i, String str);

    public static String GetLocalizedString(STRING_ID id) {
        return getLocalString(id.ordinal(), GetLocale());
    }

    public static String GetLocale() {
        String lang;
        Locale defaultLocale = Locale.getDefault();
        if (defaultLocale == null || (lang = defaultLocale.getLanguage()) == null) {
            return LANG_ENGLISH;
        }
        if (lang.equals("zh")) {
            StringBuilder builder = new StringBuilder(10);
            builder.append(lang);
            builder.append("_");
            builder.append(defaultLocale.getCountry());
            String language = builder.toString();
            return language;
        }
        return lang;
    }
}
