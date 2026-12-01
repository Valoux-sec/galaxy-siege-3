package com.adobe.air.wand.message.json;

import com.adobe.air.wand.message.Message;
import com.adobe.air.wand.message.MessageDataArray;
import com.adobe.air.wand.message.MessageDataObject;
import com.adobe.air.wand.message.MessageManager;
import com.adobe.air.wand.message.Notification;
import com.adobe.air.wand.message.Request;
import com.adobe.air.wand.message.Response;
import com.google.android.gms.plus.PlusShare;
import org.json.JSONArray;
import org.json.JSONObject;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class JSONMessageManager extends MessageManager {
    @Override // com.adobe.air.wand.message.MessageManager
    public MessageDataObject createDataObject() {
        return new JSONMessageDataObject();
    }

    @Override // com.adobe.air.wand.message.MessageManager
    public MessageDataArray createDataArray() {
        return new JSONMessageDataArray();
    }

    @Override // com.adobe.air.wand.message.MessageManager
    public String serializeMessage(Message message) throws Exception {
        return createJSONMessage(message).toString();
    }

    @Override // com.adobe.air.wand.message.MessageManager
    public Message deserializeWandMessage(String wandMessage) throws Exception {
        return createWandMessage(new JSONObject(wandMessage));
    }

    @Override // com.adobe.air.wand.message.MessageManager
    public Request createWandRequest(String title, String taskID, MessageDataArray args) throws Exception {
        Request.Header header = new Request.Header(title, taskID, System.currentTimeMillis());
        if (args == null) {
            args = new JSONMessageDataArray();
        }
        Request.Data data = new Request.Data(args);
        return new Request(header, data);
    }

    @Override // com.adobe.air.wand.message.MessageManager
    public Response createWandResponse(String title, String taskID, MessageDataObject result, Response.Status status) throws Exception {
        Response.Header header = new Response.Header(title, taskID, System.currentTimeMillis(), status);
        if (result == null) {
            result = new JSONMessageDataObject();
        }
        Response.Data data = new Response.Data(result);
        return new Response(header, data);
    }

    @Override // com.adobe.air.wand.message.MessageManager
    public Notification createWandNotification(String title, MessageDataObject notification) throws Exception {
        Notification.Header header = new Notification.Header(title, System.currentTimeMillis());
        if (notification == null) {
            notification = new JSONMessageDataObject();
        }
        Notification.Data data = new Notification.Data(notification);
        return new Notification(header, data);
    }

    private static Message createWandMessage(JSONObject jsonMessage) throws Exception {
        Message message;
        Response.Status msgStatus;
        synchronized (jsonMessage) {
            JSONObject jsonHeader = jsonMessage.getJSONObject("header");
            JSONObject jsonData = jsonMessage.getJSONObject("data");
            String msgTitle = jsonHeader.getString(PlusShare.KEY_CONTENT_DEEP_LINK_METADATA_TITLE);
            String msgType = jsonHeader.getString("type");
            long msgTimestamp = jsonHeader.getLong("timestamp");
            message = null;
            if (msgType.equals(Message.Type.REQUEST.toString())) {
                String msgTaskID = jsonHeader.getString("taskID");
                JSONArray jsonArgs = jsonData.getJSONArray("arguments");
                Request.Header header = new Request.Header(msgTitle, msgTaskID, msgTimestamp);
                Request.Data data = new Request.Data(new JSONMessageDataArray(jsonArgs));
                message = new Request(header, data);
            } else if (msgType.equals(Message.Type.RESPONSE.toString())) {
                String msgTaskID2 = jsonHeader.getString("taskID");
                String jsonStatus = jsonHeader.getString("status");
                if (jsonStatus.equals(Response.Status.SUCCESS.toString())) {
                    msgStatus = Response.Status.SUCCESS;
                } else if (jsonStatus.equals(Response.Status.ERROR.toString())) {
                    msgStatus = Response.Status.ERROR;
                } else {
                    throw new Exception("Unable to fetch Response status");
                }
                JSONObject resultObject = jsonData.getJSONObject("result");
                Response.Header header2 = new Response.Header(msgTitle, msgTaskID2, msgTimestamp, msgStatus);
                Response.Data data2 = new Response.Data(new JSONMessageDataObject(resultObject));
                message = new Response(header2, data2);
            } else if (msgType.equals(Message.Type.NOTIFICATION.toString())) {
                JSONObject resultObject2 = jsonData.getJSONObject("notification");
                Notification.Header header3 = new Notification.Header(msgTitle, msgTimestamp);
                Notification.Data data3 = new Notification.Data(new JSONMessageDataObject(resultObject2));
                message = new Notification(header3, data3);
            }
        }
        return message;
    }

    private static JSONObject createJSONMessage(Message message) throws Exception {
        Message.Header header;
        JSONObject jsonMessage;
        synchronized (message) {
            Message.Type msgType = message.getHeader().getType();
            JSONObject jsonHeader = new JSONObject();
            JSONObject jsonData = new JSONObject();
            switch (msgType) {
                case REQUEST:
                    Request.Header requestHeader = (Request.Header) message.getHeader();
                    Request.Data requestData = (Request.Data) message.getData();
                    header = requestHeader;
                    jsonHeader.put("taskID", requestHeader.getTaskID());
                    jsonData.put("arguments", ((JSONMessageDataArray) requestData.getArguments()).mJSONArray);
                    break;
                case RESPONSE:
                    Response.Header responseHeader = (Response.Header) message.getHeader();
                    Response.Data responseData = (Response.Data) message.getData();
                    header = responseHeader;
                    jsonHeader.put("status", responseHeader.getStatus().toString());
                    jsonHeader.put("taskID", responseHeader.getTaskID());
                    jsonData.put("result", ((JSONMessageDataObject) responseData.getResult()).mJSONObject);
                    break;
                case NOTIFICATION:
                    Notification.Header notificationHeader = (Notification.Header) message.getHeader();
                    Notification.Data notificationData = (Notification.Data) message.getData();
                    header = notificationHeader;
                    jsonData.put("notification", ((JSONMessageDataObject) notificationData.getNotification()).mJSONObject);
                    break;
                default:
                    throw new Exception("Unsupported message type");
            }
            jsonHeader.put(PlusShare.KEY_CONTENT_DEEP_LINK_METADATA_TITLE, header.getTitle());
            jsonHeader.put("type", header.getType().toString());
            jsonHeader.put("timestamp", header.getTimestamp());
            jsonMessage = new JSONObject();
            jsonMessage.put("header", jsonHeader);
            jsonMessage.put("data", jsonData);
        }
        return jsonMessage;
    }
}
