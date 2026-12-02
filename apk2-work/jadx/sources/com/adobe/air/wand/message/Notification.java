package com.adobe.air.wand.message;

/* JADX INFO: loaded from: classes.dex */
public class Notification extends Message {

    public static class Header extends Message.Header {
        public Header(String title, long timestamp) {
            super(title, Message.Type.NOTIFICATION, timestamp);
        }
    }

    public static class Data extends Message.Data {
        MessageDataObject mNotification = null;

        public Data(MessageDataObject notification) {
            setNotification(notification);
        }

        public Object getNotification() {
            return this.mNotification;
        }

        public void setNotification(MessageDataObject notification) {
            this.mNotification = notification;
        }
    }

    public Notification(Header header, Data data) {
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
