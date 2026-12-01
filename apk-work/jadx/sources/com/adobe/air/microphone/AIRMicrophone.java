package com.adobe.air.microphone;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AIRMicrophone {
    public static boolean m_isEnhanced = false;
    private AIRMicrophoneRecorder m_airRecorder;
    private Thread m_thread;
    private int m_audioSource = 0;
    private int m_sampleRate = 0;
    private int m_channelConfiguration = 0;
    private int m_audioFormat = 0;
    private int m_bufferSize = 0;
    private boolean m_useEnhancedMic = false;

    public boolean Open(int sampleRate, int channelConfig, int audioFormat, int bufferSize) {
        this.m_audioSource = 1;
        this.m_sampleRate = sampleRate;
        if (audioFormat == 8) {
            this.m_audioFormat = 3;
        } else {
            if (audioFormat != 16) {
                return false;
            }
            this.m_audioFormat = 2;
        }
        if (channelConfig == 1) {
            this.m_channelConfiguration = 16;
        } else {
            if (channelConfig != 2) {
                return false;
            }
            this.m_channelConfiguration = 12;
        }
        this.m_bufferSize = bufferSize;
        this.m_airRecorder = new AIRMicrophoneRecorder(this.m_audioSource, this.m_sampleRate, this.m_channelConfiguration, this.m_audioFormat, this.m_bufferSize);
        this.m_airRecorder.setIsEnhanced(this.m_useEnhancedMic);
        this.m_thread = new Thread(this.m_airRecorder);
        this.m_thread.start();
        if (!this.m_airRecorder.Open().booleanValue()) {
            return false;
        }
        this.m_airRecorder.setRecording(true);
        return true;
    }

    public void Close() {
        this.m_airRecorder.setRecording(false);
    }

    public byte[] GetNextBuffer() {
        byte[] arr = this.m_airRecorder.getBuffer();
        return arr;
    }

    public void setEnhanced(boolean val) {
        this.m_useEnhancedMic = val;
        m_isEnhanced = val;
    }
}
