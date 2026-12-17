// THE WRAPPER (O-347, Howell 2026-12-08: "I am now willing to let the Android
// app be a wrapper"). One screen, one page: the public door's own page, read
// out of the package. The page believes it stands at the Bible's public
// address, so the engine needs no word about Android; every request it makes
// to that address is answered here from the packed files, and anything the
// package does not hold is a plain 404. The app declares no internet
// permission, so there is nowhere else for a request to go.
//
// Plain platform classes only, no libraries: the laptop that builds this has
// 3.6 GB of memory and the build is the SDK's own tools run by hand.
package com.bibliacatholica.app;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.graphics.Color;
import android.net.Uri;
import android.os.Bundle;
import android.view.View;
import android.view.Window;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.util.HashMap;
import java.util.Map;

public class MainActivity extends Activity {
    static final String HOST = "bibliacatholica.com";
    static final String HOME = "https://" + HOST + "/";
    static final String ROOT = "www";
    // The volume's sepia, so no white shows before the page paints.
    static final int GROUND = Color.rgb(0xd4, 0xa5, 0x74);

    private WebView page;

    @Override
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        Window w = getWindow();
        w.setStatusBarColor(GROUND);
        w.setNavigationBarColor(GROUND);
        w.getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR);

        page = new WebView(this);
        page.setBackgroundColor(GROUND);
        page.setOverScrollMode(View.OVER_SCROLL_NEVER);
        page.setVerticalScrollBarEnabled(false);
        page.setHorizontalScrollBarEnabled(false);
        WebSettings s = page.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);          // bookmarks and the last place read
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        s.setSupportZoom(false);
        s.setTextZoom(100);                    // the engine measures its own text
        s.setMediaPlaybackRequiresUserGesture(false);
        page.setWebViewClient(new Door());
        setContentView(page);

        if (saved != null) page.restoreState(saved);
        else page.loadUrl(HOME);
    }

    @Override
    protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        page.saveState(out);
    }

    // The engine has no pages to go back through: its levels change by its
    // own gestures, so the phone's back gesture leaves the app.
    @Override
    public void onBackPressed() {
        moveTaskToBack(true);
    }

    private final class Door extends WebViewClient {
        @Override
        public WebResourceResponse shouldInterceptRequest(WebView view, WebResourceRequest request) {
            Uri u = request.getUrl();
            if (!"https".equals(u.getScheme()) || !HOST.equals(u.getHost())) return refuse(404, "Not Found");
            String path = u.getPath();
            if (path == null || path.isEmpty() || path.endsWith("/")) path = (path == null ? "/" : path) + "index.html";
            if (path.contains("..")) return refuse(404, "Not Found");
            try {
                InputStream in = getAssets().open(ROOT + path);
                Map<String, String> head = new HashMap<>();
                head.put("Cache-Control", "no-cache");
                head.put("Access-Control-Allow-Origin", HOME.substring(0, HOME.length() - 1));
                WebResourceResponse r = new WebResourceResponse(kind(path), text(path) ? "utf-8" : null, in);
                r.setStatusCodeAndReasonPhrase(200, "OK");
                r.setResponseHeaders(head);
                return r;
            } catch (IOException missing) {
                return refuse(404, "Not Found");
            }
        }

        @Override
        public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
            Uri u = request.getUrl();
            if ("https".equals(u.getScheme()) && HOST.equals(u.getHost())) return false;
            // Anything else the reader tapped — a mail address, another site —
            // belongs to the phone, not to this page.
            try {
                String scheme = u.getScheme();
                Intent out = new Intent("mailto".equals(scheme) ? Intent.ACTION_SENDTO : Intent.ACTION_VIEW, u);
                startActivity(out);
            } catch (ActivityNotFoundException none) {
                // no app on the phone answers it; the page stays where it is
            }
            return true;
        }
    }

    static WebResourceResponse refuse(int code, String why) {
        WebResourceResponse r = new WebResourceResponse("text/plain", "utf-8", new ByteArrayInputStream(new byte[0]));
        r.setStatusCodeAndReasonPhrase(code, why);
        return r;
    }

    static boolean text(String path) {
        String k = kind(path);
        return k.startsWith("text/") || k.equals("application/json") || k.equals("application/javascript")
            || k.equals("image/svg+xml") || k.equals("application/manifest+json");
    }

    static String kind(String path) {
        int dot = path.lastIndexOf('.');
        String ext = dot < 0 ? "" : path.substring(dot + 1).toLowerCase();
        switch (ext) {
            case "html": return "text/html";
            case "js": case "mjs": return "application/javascript";
            case "css": return "text/css";
            case "json": return "application/json";
            case "webmanifest": return "application/manifest+json";
            case "svg": return "image/svg+xml";
            case "png": return "image/png";
            case "jpg": case "jpeg": return "image/jpeg";
            case "webp": return "image/webp";
            case "gif": return "image/gif";
            case "ico": return "image/x-icon";
            case "woff2": return "font/woff2";
            case "woff": return "font/woff";
            case "ttf": return "font/ttf";
            case "otf": return "font/otf";
            case "mp4": return "video/mp4";
            case "webm": return "video/webm";
            case "mp3": return "audio/mpeg";
            case "txt": return "text/plain";
            default: return "application/octet-stream";
        }
    }
}
