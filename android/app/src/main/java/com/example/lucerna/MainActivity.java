package com.example.lucerna;

import android.content.Intent;
import android.os.Bundle;
import androidx.annotation.NonNull;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;

public class MainActivity extends FlutterActivity {
    private OpenedBookChannel openedBookChannel;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        boolean isFreshLaunch = savedInstanceState == null;
        if (isFreshLaunch && openedBookChannel != null) {
            openedBookChannel.receive(getIntent());
        }
    }

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        openedBookChannel = new OpenedBookChannel(
            getApplicationContext(),
            flutterEngine.getDartExecutor().getBinaryMessenger()
        );
    }

    @Override
    protected void onNewIntent(@NonNull Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        if (openedBookChannel != null) {
            openedBookChannel.receive(intent);
        }
    }
}
