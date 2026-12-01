package com.adobe.air.wand.message.json;

import com.adobe.air.wand.message.MessageDataArray;
import com.adobe.air.wand.message.MessageDataObject;
import org.json.JSONArray;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class JSONMessageDataObject implements MessageDataObject {
    final JSONObject mJSONObject;

    public JSONMessageDataObject() {
        this.mJSONObject = new JSONObject();
    }

    public JSONMessageDataObject(JSONObject object) {
        this.mJSONObject = object;
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public boolean getBoolean(String name) throws Exception {
        return this.mJSONObject.getBoolean(name);
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public int getInt(String name) throws Exception {
        return this.mJSONObject.getInt(name);
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public long getLong(String name) throws Exception {
        return this.mJSONObject.getLong(name);
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public double getDouble(String name) throws Exception {
        return this.mJSONObject.getDouble(name);
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public String getString(String name) throws Exception {
        return this.mJSONObject.getString(name);
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public MessageDataObject getObject(String name) throws Exception {
        return new JSONMessageDataObject(this.mJSONObject.getJSONObject(name));
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public MessageDataArray getArray(String name) throws Exception {
        return new JSONMessageDataArray(this.mJSONObject.getJSONArray(name));
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public MessageDataObject put(String name, boolean value) throws Exception {
        this.mJSONObject.put(name, value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public MessageDataObject put(String name, int value) throws Exception {
        this.mJSONObject.put(name, value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public MessageDataObject put(String name, long value) throws Exception {
        this.mJSONObject.put(name, value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public MessageDataObject put(String name, double value) throws Exception {
        this.mJSONObject.put(name, value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public MessageDataObject put(String name, String value) throws Exception {
        this.mJSONObject.put(name, value);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public MessageDataObject put(String name, MessageDataObject value) throws Exception {
        this.mJSONObject.put(name, ((JSONMessageDataObject) value).mJSONObject);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public MessageDataObject put(String name, MessageDataArray value) throws Exception {
        this.mJSONObject.put(name, ((JSONMessageDataArray) value).mJSONArray);
        return this;
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public boolean has(String name) {
        return this.mJSONObject.has(name);
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public String[] getNames() {
        JSONArray jsonNames = this.mJSONObject.names();
        if (jsonNames == null) {
            return null;
        }
        String[] names = new String[this.mJSONObject.length()];
        for (int i = 0; i < names.length; i++) {
            try {
                names[i] = jsonNames.getString(i);
            } catch (Exception e) {
                names[i] = "";
            }
        }
        return names;
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public boolean remove(String name) {
        return this.mJSONObject.remove(name) != null;
    }

    @Override // com.adobe.air.wand.message.MessageDataObject
    public int length() {
        return this.mJSONObject.length();
    }
}
