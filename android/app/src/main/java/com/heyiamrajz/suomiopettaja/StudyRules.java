package com.heyiamrajz.suomiopettaja;
import java.text.Normalizer;
import java.util.Locale;
public final class StudyRules {
    private StudyRules() {}
    public static String normalize(String s) {
        return Normalizer.normalize(s, Normalizer.Form.NFC).trim().toLowerCase(Locale.ROOT).replaceAll("[.!?]+$", "").trim().replaceAll("\\s+", " ");
    }
    public static boolean correct(String given, String expected) { return normalize(given).equals(normalize(expected)); }
    public static int best(int old, int score, int total) { return Math.max(old, Math.max(0, Math.min(score, total))); }
    public static int xpGain(int old, int score, int total) { return 10 * (best(old, score, total) - old); }
    public static boolean passed(int score, int total) { return total > 0 && score * 10 >= 7 * total; }
    public static int nextInterval(int old, boolean correct) { return correct ? Math.max(1, Math.min(30, old * 2)) : 0; }
}
