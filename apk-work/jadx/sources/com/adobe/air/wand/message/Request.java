package com.adobe.air.wand.message;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class Request extends Message {

    public static class Header extends Message.Header {
        protected String mTaskID;

        public Header(String title, String taskID, long timestamp) {
            super(title, Message.Type.REQUEST, timestamp);
            this.mTaskID = "";
            this.mTaskID = taskID;
        }

        public String getTaskID() {
            return this.mTaskID;
        }

        public void setTaskID(String taskID) {
            this.mTaskID = taskID;
        }
    }

    public static class Data extends Message.Data {
        MessageDataArray mArguments = null;

        public Data(MessageDataArray args) {
            setArguments(args);
        }

        public MessageDataArray getArguments() {
            return this.mArguments;
        }

        public void setArguments(MessageDataArray args) {
            this.mArguments = args;
        }
    }

    public Request(Header header, Data data) {
        super(header, data);
    }

    @Override // com.adobe.air.wand.message.Message
    public Header getHeader() {
        return (Header) this.mHeader;
    }

    @Override // com.adobe.air.wand.message.Message
    public Data getData() {
        return (Data) this.mData;
    }
}
