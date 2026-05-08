package com.example.safenet_ai_app;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.EventChannel;

import android.view.KeyEvent;
import android.os.Handler;

public class MainActivity extends FlutterActivity {

    private static final String VOLUME_CHANNEL = "volume_button_events";
    private EventChannel.EventSink eventSink;

    private boolean isPressed = false;
    private Handler handler = new Handler();
    private Runnable longPressRunnable;

    @Override
    public void configureFlutterEngine(FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);

        new EventChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), VOLUME_CHANNEL)
                .setStreamHandler(new EventChannel.StreamHandler() {

                    @Override
                    public void onListen(Object arguments, EventChannel.EventSink events) {
                        eventSink = events;
                    }

                    @Override
                    public void onCancel(Object arguments) {
                        eventSink = null;
                    }
                });
    }

    @Override
    public boolean onKeyDown(int keyCode, KeyEvent event) {

        if (keyCode == KeyEvent.KEYCODE_VOLUME_UP || keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) {

            if (!isPressed) {

                isPressed = true;

                longPressRunnable = new Runnable() {
                    @Override
                    public void run() {
                        if (eventSink != null) {
                            eventSink.success("long_press");
                        }
                    }
                };

                handler.postDelayed(longPressRunnable, 1500); // 1.5 sec long press
            }

            return true;
        }

        return super.onKeyDown(keyCode, event);
    }

    @Override
    public boolean onKeyUp(int keyCode, KeyEvent event) {

        if (keyCode == KeyEvent.KEYCODE_VOLUME_UP || keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) {

            isPressed = false;
            handler.removeCallbacks(longPressRunnable);

            return true;
        }

        return super.onKeyUp(keyCode, event);
    }
}