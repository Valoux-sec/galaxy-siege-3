package com.google.android.gms.games.multiplayer.realtime;

import java.util.List;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public interface RoomStatusUpdateListener {
    void onConnectedToRoom(Room room);

    void onDisconnectedFromRoom(Room room);

    void onP2PConnected(String str);

    void onP2PDisconnected(String str);

    void onPeerDeclined(Room room, List<String> list);

    void onPeerInvitedToRoom(Room room, List<String> list);

    void onPeerJoined(Room room, List<String> list);

    void onPeerLeft(Room room, List<String> list);

    void onPeersConnected(Room room, List<String> list);

    void onPeersDisconnected(Room room, List<String> list);

    void onRoomAutoMatching(Room room);

    void onRoomConnecting(Room room);
}
