package cc.bgb.tsuxray;

import android.app.Activity;
import android.content.Intent;
import android.content.res.AssetManager;
import android.net.VpnService;
import android.os.Bundle;
import android.webkit.JavascriptInterface;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Toast;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;

import cc.bgb.tsuxray.mobile.Answer;
import cc.bgb.tsuxray.mobile.Mobile;

public class MainActivity extends Activity {
    private static final int VPN_REQUEST = 1001;
    private WebView web;
    private String pendingConfig;
    private String pendingOpts;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        web = new WebView(this);
        WebSettings ws = web.getSettings();
        ws.setJavaScriptEnabled(true);
        ws.setDomStorageEnabled(true);
        ws.setAllowFileAccess(true);
        ws.setAllowContentAccess(true);
        ws.setDatabaseEnabled(true);
        web.setWebViewClient(new WebViewClient());
        web.addJavascriptInterface(new Bridge(), "AndroidBridge");
        setContentView(web);
        web.loadUrl("file:///android_asset/ui/index.html");
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode == VPN_REQUEST) {
            if (resultCode == RESULT_OK && pendingConfig != null) {
                launchVpn(pendingConfig, pendingOpts);
            } else {
                Toast.makeText(this, "未授予 VPN 权限", Toast.LENGTH_SHORT).show();
            }
            pendingConfig = null;
            pendingOpts = null;
        }
    }

    private void prepareAndStart(String config, String opts) {
        Intent prep = VpnService.prepare(this);
        if (prep == null) {
            launchVpn(config, opts);
        } else {
            pendingConfig = config;
            pendingOpts = opts;
            startActivityForResult(prep, VPN_REQUEST);
        }
    }

    private void launchVpn(String config, String opts) {
        Intent i = new Intent(this, TsuXrayVpnService.class);
        i.setAction(TsuXrayVpnService.ACTION_START);
        i.putExtra("config", config);
        i.putExtra("opts", opts);
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            startForegroundService(i);
        } else {
            startService(i);
        }
    }

    private class Bridge {
        @JavascriptInterface
        public String call(String method, String argsJson) {
            try {
                JSONArray args = new JSONArray(argsJson == null ? "[]" : argsJson);
                JSONObject out = new JSONObject();
                switch (method) {
                    case "platform":
                        out.put("platform", "android");
                        out.put("version", "0.4.6");
                        out.put("configDir", getFilesDir().getAbsolutePath());
                        break;
                    case "version":
                        out.put("value", safeVersion());
                        return quote(safeVersion());
                    case "readAsset": {
                        String p = args.optString(0, "");
                        out.put("value", readAsset(p));
                        return quote(readAsset(p));
                    }
                    case "start": {
                        String config = args.optString(0, "");
                        String opts = args.optString(1, "{}");
                        prepareAndStart(config, opts);
                        out.put("ok", true);
                        break;
                    }
                    case "stop":
                        TsuXrayVpnService.stopVpn(MainActivity.this);
                        out.put("ok", true);
                        break;
                    case "status":
                        return TsuXrayVpnService.statusJson();
                    case "logs":
                        return quote(Mobile.logs());
                    case "control": {
                        String m = args.optString(0, "GET");
                        String target = args.optString(1, "/status");
                        String body = args.optString(2, "");
                        Answer a = Mobile.tunnelControl(m, target, body);
                        JSONObject r = new JSONObject();
                        r.put("status", a.getStatus());
                        r.put("body", new String(a.getBody(), StandardCharsets.UTF_8));
                        return r.toString();
                    }
                    default:
                        out.put("error", "unknown method " + method);
                }
                return out.toString();
            } catch (Throwable t) {
                try {
                    return new JSONObject().put("error", String.valueOf(t.getMessage())).toString();
                } catch (Exception e) {
                    return "{\"error\":\"bridge failure\"}";
                }
            }
        }
    }

    private static String quote(String s) throws Exception {
        return JSONObject.quote(s == null ? "" : s);
    }

    private static String safeVersion() {
        try { return Mobile.version(); } catch (Throwable t) { return ""; }
    }

    private String readAsset(String rel) {
        try {
            AssetManager am = getAssets();
            InputStream in = am.open(rel);
            BufferedReader br = new BufferedReader(new InputStreamReader(in, StandardCharsets.UTF_8));
            StringBuilder sb = new StringBuilder();
            String line;
            while ((line = br.readLine()) != null) sb.append(line).append('\n');
            br.close();
            return sb.toString();
        } catch (Throwable t) {
            return "";
        }
    }
}
