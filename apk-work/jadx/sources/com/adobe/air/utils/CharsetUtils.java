package com.adobe.air.utils;

import java.nio.ByteBuffer;
import java.nio.CharBuffer;
import java.nio.charset.CharacterCodingException;
import java.nio.charset.Charset;
import java.nio.charset.CharsetDecoder;
import java.nio.charset.CharsetEncoder;
import java.nio.charset.CodingErrorAction;
import java.util.SortedMap;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class CharsetUtils {
    public static final String LOG_TAG = CharsetUtils.class.toString();
    public static final char[] EMPTY_CARRAY = new char[0];
    public static final byte[] EMPTY_BARRAY = new byte[0];

    public static byte[] utf16ToUtf8(char[] utf16Buf) {
        try {
            Charset dst = Charset.forName("UTF-8");
            CharsetEncoder enc = dst.newEncoder();
            ByteBuffer buf = enc.encode(CharBuffer.wrap(utf16Buf));
            byte[] utf8Buf = buf.array();
            if (utf8Buf == null) {
                return EMPTY_BARRAY;
            }
            return utf8Buf;
        } catch (Exception e) {
            return EMPTY_BARRAY;
        }
    }

    public static char[] mbcsToUtf16(byte[] mbcsBuf) {
        try {
            Charset src = Charset.forName("ISO-8859-1");
            CharsetDecoder dec = src.newDecoder();
            CharBuffer buf = dec.decode(ByteBuffer.wrap(mbcsBuf));
            char[] utf16Buf = buf.array();
            if (utf16Buf == null) {
                return EMPTY_CARRAY;
            }
            return utf16Buf;
        } catch (Exception e) {
            return EMPTY_CARRAY;
        }
    }

    public static byte[] mbcsToUtf8(byte[] mbcsBuf) {
        char[] utf16Buf = mbcsToUtf16(mbcsBuf);
        byte[] utf8Buf = utf16ToUtf8(utf16Buf);
        return utf8Buf;
    }

    public static CharBuffer DecodeBuffer(byte[] buf, String charsetName) throws CharacterCodingException {
        Charset src = Charset.forName(charsetName);
        CharsetDecoder decoder = src.newDecoder();
        decoder.onUnmappableCharacter(CodingErrorAction.REPLACE);
        return decoder.decode(ByteBuffer.wrap(buf));
    }

    public static byte[] ConvertMBCStoUTF16(byte[] mbcs, String charsetName) {
        try {
            CharBuffer cbuf = DecodeBuffer(mbcs, charsetName);
            Charset dst = Charset.forName("UTF-16LE");
            ByteBuffer bbuf = dst.encode(cbuf);
            return bbuf.array();
        } catch (Exception e) {
            return EMPTY_BARRAY;
        }
    }

    public static byte[] ConvertUTF16toMBCS(byte[] utf16, String charsetName) {
        try {
            CharBuffer cbuf = DecodeBuffer(utf16, "UTF-16LE");
            Charset dst = Charset.forName(charsetName);
            CharsetEncoder encoder = dst.newEncoder();
            encoder.onUnmappableCharacter(CodingErrorAction.REPLACE);
            ByteBuffer bbuf = encoder.encode(cbuf);
            return bbuf.array();
        } catch (Exception e) {
            return EMPTY_BARRAY;
        }
    }

    public static byte[] ConvertUTF8toMBCS(byte[] utf8, String charsetName) {
        try {
            CharBuffer cbuf = DecodeBuffer(utf8, "UTF-8");
            Charset dst = Charset.forName(charsetName);
            CharsetEncoder encoder = dst.newEncoder();
            encoder.onUnmappableCharacter(CodingErrorAction.REPLACE);
            ByteBuffer bbuf = encoder.encode(cbuf);
            return bbuf.array();
        } catch (Exception e) {
            return EMPTY_BARRAY;
        }
    }

    public static byte[] ConvertMBCStoUTF8(byte[] mbcs, String charsetName) {
        try {
            CharBuffer cbuf = DecodeBuffer(mbcs, charsetName);
            Charset dst = Charset.forName("UTF-8");
            CharsetEncoder encoder = dst.newEncoder();
            ByteBuffer bbuf = encoder.encode(cbuf);
            return bbuf.array();
        } catch (Exception e) {
            return EMPTY_BARRAY;
        }
    }

    public static String QueryAvailableCharsets() {
        String allCharsets = "";
        SortedMap<String, Charset> charsetsMap = Charset.availableCharsets();
        for (String name : charsetsMap.keySet()) {
            allCharsets = allCharsets + name + " ";
        }
        return allCharsets;
    }
}
