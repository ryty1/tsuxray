package cc.bgb.tsuxray;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.content.Context;
import android.content.Intent;
import android.net.VpnService;
import android.os.Build;
import android.os.ParcelFileDescriptor;
import android.util.Log;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;

import cc.bgb.tsuxray.mobile.Answer;
import cc.bgb.tsuxray.mobile.Mobile;
import cc.bgb.tsuxray.mobile.PacketFlow;

public class TsuXrayVpnService extends VpnService implements PacketFlow {
    private static final String TAG = "TsuXrayVpn";
    public static final String ACTION_START = "cc.bgb.tsuxray.START";
    public static final String ACTION_STOP = "cc.bgb.tsuxray.STOP";

    private static volatile TsuXrayVpnService instance;
    private static volatile boolean running = false;
    private static volatile String lastError = "";
    private static volatile String settingsJson = "";

    private ParcelFileDescriptor tunFd;
    private FileInputStream tunIn;
    private FileOutputStream tunOut;
    private Thread worker;
    private Thread reader;
    private volatile boolean stopping = false;

    @Override
    public void onCreate() {
        super.onCreate();
        instance = this;
        createChannel();
    }

    private void createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
            NotificationChannel ch = new NotificationChannel("tsuxray", "TsuXray", NotificationManager.IMPORTANCE_LOW);
            ch.setDescription("TsuXray VPN");
            nm.createNotificationChannel(ch);
        }
    }

    private Notification buildNotification() {
        Notification.Builder b;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            b = new Notification.Builder(this, "tsuxray");
        } else {
            b = new Notification.Builder(this);
        }
        return b.setContentTitle("TsuXray")
                .setContentText("隧道已连接")
                .setSmallIcon(android.R.drawable.ic_menu_share)
                .setOngoing(true)
                .build();
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent == null) return START_NOT_STICKY;
        String action = intent.getAction();
        if (ACTION_STOP.equals(action)) {
            stopVpn(this);
            return START_NOT_STICKY;
        }
        if (!ACTION_START.equals(action)) return START_NOT_STICKY;
        final String config = intent.getStringExtra("config");
        final String optsStr = intent.getStringExtra("opts");
        if (config == null) {
            lastError = "缺少配置";
            stopSelf();
            return START_NOT_STICKY;
        }
        if (running || worker != null) {
            stopVpn(this);
        }
        stopping = false;
        lastError = "";
        settingsJson = "";
        startForeground(1, buildNotification());
        worker = new Thread(() -> runTunnel(config, optsStr), "tsuxray-start");
        worker.start();
        return START_STICKY;
    }

    private void runTunnel(String config, String optsStr) {
        try {
            JSONObject opts = new JSONObject(optsStr == null ? "{}" : optsStr);
            int last = opts.optInt("tunLast", 2);
            if (last < 2 || last > 250) last = 2;
            boolean ipv6Tunnel = opts.optBoolean("ipv6Tunnel", false);
            int mtu = opts.optInt("mtu", 1280);
            JSONArray dns = opts.optJSONArray("dns");

            VpnService.Builder b = new Builder();
            b.setSession("TsuXray");
            b.setMtu(mtu);
            b.addAddress("10.9.0." + last, 24);
            b.addRoute("0.0.0.0", 0);
            if (ipv6Tunnel) {
                b.addAddress(String.format("fd09::%x", last), 64);
                b.addRoute("::", 0);
            }
            if (dns != null) {
                for (int i = 0; i < dns.length(); i++) {
                    String d = dns.optString(i, "");
                    if (!d.isEmpty()) {
                        try { b.addDnsServer(d); } catch (Throwable ignored) {}
                    }
                }
            }
            try {
                b.addDisallowedApplication(getPackageName());
            } catch (Throwable ignored) {}
            tunFd = b.establish();
            if (tunFd == null) throw new IllegalStateException("VpnService.establish 返回空");
            tunIn = new FileInputStream(tunFd.getFileDescriptor());
            tunOut = new FileOutputStream(tunFd.getFileDescriptor());

            File stateDir = new File(getFilesDir(), "state");
            if (!stateDir.exists()) stateDir.mkdirs();
            settingsJson = Mobile.startTunnel(config, stateDir.getAbsolutePath(), this);
            running = true;
            Log.i(TAG, "tunnel started: " + settingsJson);

            reader = new Thread(() -> {
                byte[] buf = new byte[32768];
                try {
                    while (!stopping && running) {
                        int n = tunIn.read(buf);
                        if (n <= 0) continue;
                        byte[] pkt = Arrays.copyOf(buf, n);
                        try { Mobile.inputPacket(pkt); } catch (Throwable t) { Log.w(TAG, "inputPacket: " + t); }
                    }
                } catch (Throwable t) {
                    if (!stopping) Log.w(TAG, "tun read ended: " + t);
                }
            }, "tsuxray-tun-read");
            reader.start();
        } catch (Throwable t) {
            lastError = String.valueOf(t.getMessage());
            Log.e(TAG, "start failed", t);
            running = false;
            cleanup();
            stopSelf();
        }
    }

    @Override
    public void writePacket(byte[] packet) {
        try {
            FileOutputStream out = tunOut;
            if (out != null && running && packet != null) {
                synchronized (this) { out.write(packet); }
            }
        } catch (Throwable t) {
            Log.w(TAG, "writePacket: " + t);
        }
    }

    @Override
    public void changeSettings(String settings) {
        settingsJson = settings == null ? "" : settings;
    }

    @Override
    public long memoryLeft() {
        return 0;
    }

    private void cleanup() {
        try { Mobile.stopTunnel(); } catch (Throwable ignored) {}
        try { if (tunIn != null) tunIn.close(); } catch (Throwable ignored) {}
        try { if (tunOut != null) tunOut.close(); } catch (Throwable ignored) {}
        try { if (tunFd != null) tunFd.close(); } catch (Throwable ignored) {}
        tunIn = null; tunOut = null; tunFd = null;
        running = false;
    }

    @Override
    public void onRevoke() {
        stopVpn(this);
    }

    @Override
    public void onDestroy() {
        stopVpn(this);
        instance = null;
        super.onDestroy();
    }

    public static void stopVpn(Context ctx) {
        TsuXrayVpnService svc = instance;
        if (svc != null) {
            svc.stopping = true;
            svc.cleanup();
            try { svc.stopForeground(true); } catch (Throwable ignored) {}
            try { svc.stopSelf(); } catch (Throwable ignored) {}
        }
    }

    public static String statusJson() {
        try {
            JSONObject out = new JSONObject();
            if (!running) {
                out.put("offline", true);
                out.put("running", false);
                if (!lastError.isEmpty()) out.put("error", lastError);
                return out.toString();
            }
            Answer a = Mobile.tunnelControl("GET", "/status", "");
            String body = new String(a.getBody(), StandardCharsets.UTF_8);
            try {
                JSONObject j = new JSONObject(body);
                j.put("running", true);
                j.put("offline", false);
                if (!j.has("version")) j.put("version", Mobile.version());
                return j.toString();
            } catch (Throwable parse) {
                out.put("running", true);
                out.put("offline", false);
                out.put("version", Mobile.version());
                out.put("raw", body);
                return out.toString();
            }
        } catch (Throwable t) {
            try {
                return new JSONObject().put("offline", true).put("running", false)
                        .put("error", String.valueOf(t.getMessage())).toString();
            } catch (Exception e) {
                return "{\"offline\":true,\"running\":false}";
            }
        }
    }
}
