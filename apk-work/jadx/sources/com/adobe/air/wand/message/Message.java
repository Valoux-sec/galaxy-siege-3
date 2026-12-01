package com.adobe.air.wand.message;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public abstract class Message {
    protected final Data mData;
    protected final Header mHeader;

    public static abstract class Data {
    }

    public enum Type {
        REQUEST("REQUEST"),
        RESPONSE("RESPONSE"),
        NOTIFICATION("NOTIFICATION");

        private final String mType;

        Type(String type) {
            this.mType = type;
        }

        @Override // java.lang.Enum
        public String toString() {
            return this.mType;
        }
    }

    public static abstract class Header {
        protected long mTimestamp;
        protected String mTitle;
        protected Type mType;

        public Header(String title, Type type, long timestamp) {
            this.mTitle = null;
            this.mType = null;
            this.mTimestamp = 0L;
            this.mTitle = title;
            this.mType = type;
            this.mTimestamp = timestamp;
        }

        public String getTitle() {
            return this.mTitle;
        }

        public Type getType() {
            return this.mType;
        }

        public long getTimestamp() {
            return this.mTimestamp;
        }

        public void setTitle(String title) {
            this.mTitle = title;
        }

        public void setType(Type type) {
            this.mType = type;
        }

        public void setTimestamp(long timestamp) {
            this.mTimestamp = timestamp;
        }
    }

    public Header getHeader() {
        return this.mHeader;
    }

    public Data getData() {
        return this.mData;
    }

    public Message(Header header, Data data) {
        this.mHeader = header;
        this.mData = data;
    }
}
