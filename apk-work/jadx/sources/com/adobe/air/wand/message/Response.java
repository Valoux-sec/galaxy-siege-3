package com.adobe.air.wand.message;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class Response extends Message {

    public enum Status {
        SUCCESS("SUCCESS"),
        ERROR("ERROR");

        private final String mStatus;

        Status(String status) {
            this.mStatus = status;
        }

        @Override // java.lang.Enum
        public String toString() {
            return this.mStatus;
        }
    }

    public static class Header extends Message.Header {
        protected Status mStatus;
        protected String mTaskID;

        public Header(String title, String taskID, long timestamp, Status status) {
            super(title, Message.Type.RESPONSE, timestamp);
            this.mStatus = null;
            this.mTaskID = "";
            this.mStatus = status;
            this.mTaskID = taskID;
        }

        public Status getStatus() {
            return this.mStatus;
        }

        public void setStatus(Status status) {
            this.mStatus = status;
        }

        public String getTaskID() {
            return this.mTaskID;
        }

        public void setTaskID(String taskID) {
            this.mTaskID = taskID;
        }
    }

    public static class Data extends Message.Data {
        protected MessageDataObject mResult = null;

        public Data(MessageDataObject result) {
            setResult(result);
        }

        public Object getResult() {
            return this.mResult;
        }

        public void setResult(MessageDataObject result) {
            this.mResult = result;
        }
    }

    public Response(Header header, Data data) {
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
