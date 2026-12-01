package android.support.v4.view.accessibility;

import android.view.View;
import android.view.accessibility.AccessibilityNodeInfo;

/* JADX INFO: loaded from: C:\Users\valen\.config\freebuff-desktop\local-projects\4c53fc8a-3c37-41c4-bfbb-9cb07d1f6d7c\apk-work\apk\classes.dex */
class AccessibilityNodeInfoCompatJellybeanMr1 {
    AccessibilityNodeInfoCompatJellybeanMr1() {
    }

    public static void setLabelFor(Object info, View labeled) {
        ((AccessibilityNodeInfo) info).setLabelFor(labeled);
    }

    public static void setLabelFor(Object info, View root, int virtualDescendantId) {
        ((AccessibilityNodeInfo) info).setLabelFor(root, virtualDescendantId);
    }

    public static Object getLabelFor(Object info) {
        return ((AccessibilityNodeInfo) info).getLabelFor();
    }

    public static void setLabeledBy(Object info, View labeled) {
        ((AccessibilityNodeInfo) info).setLabeledBy(labeled);
    }

    public static void setLabeledBy(Object info, View root, int virtualDescendantId) {
        ((AccessibilityNodeInfo) info).setLabeledBy(root, virtualDescendantId);
    }

    public static Object getLabeledBy(Object info) {
        return ((AccessibilityNodeInfo) info).getLabeledBy();
    }
}
