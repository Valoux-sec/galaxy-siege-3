package com.adobe.air.wand.message.json;

import com.adobe.air.wand.message.MessageDataArray;
import com.adobe.air.wand.message.MessageDataObject;
import org.json.JSONArray;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class JSONMessageDataArray implements MessageDataArray {
    final JSONArray mJSONArray;

    public JSONMessageDataArray() {
        this.mJSONArray = new JSONArray();
    }

    public JSONMessageDataArray(JSONArray array) {
        this.mJSONArray = array;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public boolean getBoolean(int index) throws Exception {
        return this.mJSONArray.getBoolean(index);
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public int getInt(int index) throws Exception {
        return this.mJSONArray.getInt(index);
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public long getLong(int index) throws Exception {
        return this.mJSONArray.getLong(index);
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public double getDouble(int index) throws Exception {
        return this.mJSONArray.getDouble(index);
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public String getString(int index) throws Exception {
        return this.mJSONArray.getString(index);
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataObject getObject(int index) throws Exception {
        return new JSONMessageDataObject(this.mJSONArray.getJSONObject(index));
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray getArray(int index) throws Exception {
        return new JSONMessageDataArray(this.mJSONArray.getJSONArray(index));
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray put(boolean value) throws Exception {
        this.mJSONArray.put(value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray put(int value) throws Exception {
        this.mJSONArray.put(value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray put(long value) throws Exception {
        this.mJSONArray.put(value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray put(double value) throws Exception {
        this.mJSONArray.put(value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray put(String value) throws Exception {
        this.mJSONArray.put(value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray put(MessageDataObject value) throws Exception {
        this.mJSONArray.put(((JSONMessageDataObject) value).mJSONObject);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray put(MessageDataArray value) throws Exception {
        this.mJSONArray.put(((JSONMessageDataArray) value).mJSONArray);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray put(int index, boolean value) throws Exception {
        this.mJSONArray.put(index, value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray put(int index, int value) throws Exception {
        this.mJSONArray.put(index, value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray put(int index, long value) throws Exception {
        this.mJSONArray.put(index, value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray put(int index, double value) throws Exception {
        this.mJSONArray.put(index, value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray put(int index, String value) throws Exception {
        this.mJSONArray.put(index, value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray put(int index, MessageDataObject value) throws Exception {
        this.mJSONArray.put(index, ((JSONMessageDataObject) value).mJSONObject);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public MessageDataArray put(int index, MessageDataArray value) throws Exception {
        this.mJSONArray.put(index, ((JSONMessageDataArray) value).mJSONArray);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public boolean remove(int index) {
        return false;
    }

    @Override // com.adobe.air.wand.message.MessageDataArray
    public int length() {
        return this.mJSONArray.length();
    }
}
