package com.adobe.air.microphone;

import android.media.AudioManager;
import android.media.AudioRecord;
import android.media.audiofx.AcousticEchoCanceler;
import android.media.audiofx.NoiseSuppressor;
import android.os.Build;
import android.os.Process;
import android.util.Log;
import com.adobe.air.AndroidActivityWrapper;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.util.Arrays;
import java.util.List;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
public class AIRMicrophoneRecorder implements Runnable {
    public static final String[] BLACKLIST = {"Nexus 9", "Nexus 10", "ONE A2005", "D6503"};
    private ByteBuffer mBuffer_toWrite;
    private byte[] mMicBuffer;
    private int m_audioFormat;
    private int m_audioSource;
    private int m_bufferSize;
    private int m_channelConfiguration;
    private volatile boolean m_isPaused;
    private volatile boolean m_isRecording;
    private AudioRecord m_recorder;
    private int m_sampleRate;
    private AcousticEchoCanceler echoCanceler = null;
    private NoiseSuppressor noiseSuppressor = null;
    private final Object mutex = new Object();
    public boolean m_isEnhancedMicrophone = false;
    public volatile boolean mKeepAlive = true;
    private long t_render = 0;
    private long t_analyze = 0;
    private long t_process = 0;
    private long t_capture = 0;
    public short m_delay = 0;
    private boolean hardwareAEC = false;

    public AIRMicrophoneRecorder(int audioSource, int sampleRate, int channelConfig, int audioFormat, int bufferSize) {
        this.m_audioSource = 0;
        this.m_sampleRate = 0;
        this.m_channelConfiguration = 0;
        this.m_audioFormat = 0;
        this.m_bufferSize = 0;
        this.m_audioSource = audioSource;
        this.m_sampleRate = sampleRate;
        this.m_channelConfiguration = channelConfig;
        this.m_audioFormat = audioFormat;
        this.m_bufferSize = bufferSize;
        this.mMicBuffer = new byte[this.m_bufferSize];
    }

    @Override // java.lang.Runnable
    public void run() {
        synchronized (this.mutex) {
            while (!isRecording()) {
                try {
                    this.mutex.wait();
                } catch (InterruptedException e) {
                    throw new IllegalStateException("Wait interrupted", e);
                }
            }
        }
        Process.setThreadPriority(-19);
        if (this.m_recorder != null) {
            try {
                if (this.m_isEnhancedMicrophone) {
                    AndroidActivityWrapper m_Activity = AndroidActivityWrapper.GetAndroidActivityWrapper();
                    AudioManager m_audioManager = (AudioManager) m_Activity.getActivity().getSystemService("audio");
                    m_audioManager.setMode(3);
                    if (Build.VERSION.SDK_INT >= 16) {
                        int sessionId = this.m_recorder.getAudioSessionId();
                        if (AcousticEchoCanceler.isAvailable() && NoiseSuppressor.isAvailable()) {
                            this.hardwareAEC = true;
                        } else {
                            this.hardwareAEC = false;
                        }
                        if (this.hardwareAEC) {
                            this.echoCanceler = AcousticEchoCanceler.create(sessionId);
                            if (this.echoCanceler != null) {
                                this.echoCanceler.setEnabled(true);
                            }
                            Log.d("AJAudioRecord", "IS Hardware NoiseSuppressor enabled " + NoiseSuppressor.isAvailable());
                            this.noiseSuppressor = NoiseSuppressor.create(sessionId);
                            if (this.noiseSuppressor != null) {
                                this.noiseSuppressor.setEnabled(true);
                            }
                        }
                    }
                }
                this.m_recorder.startRecording();
            } catch (IllegalStateException e2) {
            }
        }
    }

    public Boolean Open() {
        int bufferSize;
        int bufferSize2 = AudioRecord.getMinBufferSize(this.m_sampleRate, this.m_channelConfiguration, this.m_audioFormat);
        if (this.m_isEnhancedMicrophone) {
            if (this.m_bufferSize > bufferSize2) {
                bufferSize = this.m_bufferSize;
            } else {
                bufferSize = bufferSize2 * 2;
            }
            this.mBuffer_toWrite = ByteBuffer.allocateDirect(this.m_bufferSize);
        } else if (this.m_bufferSize > bufferSize2) {
            bufferSize = this.m_bufferSize;
        } else {
            bufferSize = bufferSize2 * 2;
        }
        try {
            if (this.m_isEnhancedMicrophone) {
                this.m_recorder = new AudioRecord(7, this.m_sampleRate, this.m_channelConfiguration, this.m_audioFormat, bufferSize);
            } else {
                this.m_recorder = new AudioRecord(this.m_audioSource, this.m_sampleRate, this.m_channelConfiguration, this.m_audioFormat, bufferSize);
            }
            if (this.m_recorder != null && this.m_recorder.getState() == 1) {
                return true;
            }
            return false;
        } catch (IllegalArgumentException e) {
            e.printStackTrace();
            return false;
        }
    }

    public byte[] getBuffer() {
        this.t_capture = System.currentTimeMillis();
        int result = this.m_recorder.read(this.mMicBuffer, 0, this.m_bufferSize);
        if (result != -3 && result == -2) {
        }
        if (this.m_isEnhancedMicrophone && (!this.hardwareAEC || deviceIsBlackListed())) {
            this.t_render = System.currentTimeMillis();
            doAECM();
            this.mMicBuffer = Arrays.copyOf(this.mBuffer_toWrite.array(), this.m_bufferSize);
        }
        return this.mMicBuffer;
    }

    public void setRecording(boolean recording) {
        synchronized (this.mutex) {
            this.m_isRecording = recording;
            if (this.m_isRecording) {
                this.mutex.notify();
            } else {
                if (this.m_recorder.getState() == 1) {
                    this.m_recorder.stop();
                }
                this.m_recorder.release();
            }
        }
    }

    private void doAECM() {
        try {
            MobileAEC aecm = new MobileAEC(null);
            aecm.setAecmMode(MobileAEC.AggressiveMode.MOST_AGGRESSIVE).prepare();
            ByteArrayInputStream fin = new ByteArrayInputStream(this.mMicBuffer);
            ByteArrayOutputStream fout = new ByteArrayOutputStream(this.mBuffer_toWrite.capacity());
            byte[] pcmInputCache = new byte[320];
            while (fin.read(pcmInputCache, 0, pcmInputCache.length) != -1) {
                short[] aecTmpIn = new short[160];
                short[] aecTmpOut = new short[160];
                ByteBuffer.wrap(pcmInputCache).order(ByteOrder.LITTLE_ENDIAN).asShortBuffer().get(aecTmpIn);
                this.t_analyze = System.currentTimeMillis();
                aecm.farendBuffer(aecTmpIn, 160);
                this.t_process = System.currentTimeMillis();
                this.m_delay = (short) ((this.t_render - this.t_analyze) + (this.t_process - this.t_capture));
                this.m_delay = (short) 200;
                aecm.echoCancellation(aecTmpIn, null, aecTmpOut, (short) 160, this.m_delay);
                byte[] aecBuf = new byte[320];
                ByteBuffer.wrap(aecBuf).order(ByteOrder.LITTLE_ENDIAN).asShortBuffer().put(aecTmpOut);
                fout.write(aecBuf, 0, aecBuf.length);
            }
            this.mBuffer_toWrite.clear();
            this.mBuffer_toWrite = ByteBuffer.allocateDirect(fout.size());
            this.mBuffer_toWrite.put(fout.toByteArray());
            fout.close();
            fin.close();
            aecm.close();
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    public boolean isRecording() {
        boolean z;
        synchronized (this.mutex) {
            z = this.m_isRecording;
        }
        return z;
    }

    public void setIsEnhanced(boolean val) {
        this.m_isEnhancedMicrophone = val;
    }

    public static List<String> getBlackListedModels() {
        return Arrays.asList(BLACKLIST);
    }

    public static boolean deviceIsBlackListed() {
        List<String> blacklisted = Arrays.asList(BLACKLIST);
        return blacklisted.contains(Build.MODEL);
    }
}
