package com.example.lucerna;

import android.content.ContentResolver;
import android.content.Context;
import android.content.Intent;
import android.database.Cursor;
import android.net.Uri;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.provider.OpenableColumns;
import androidx.annotation.NonNull;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

final class OpenedBookChannel implements MethodChannel.MethodCallHandler {
    private static final String CHANNEL_NAME = "lucerna/opened_books";
    private static final String BOOK_OPENED_METHOD = "bookOpened";
    private static final String TAKE_OPENED_BOOK_METHOD = "takeOpenedBook";
    private static final String NAME_KEY = "name";
    private static final String BYTES_KEY = "bytes";
    private static final String READ_FAILED_CODE = "read_failed";
    private static final String FALLBACK_FILE_NAME = "book.epub";
    private static final int READ_BUFFER_SIZE = 64 * 1024;

    private final ContentResolver contentResolver;
    private final MethodChannel channel;
    private final ExecutorService fileReader = Executors.newSingleThreadExecutor();
    private final Handler mainThread = new Handler(Looper.getMainLooper());
    private Uri waitingBookUri;

    OpenedBookChannel(Context context, BinaryMessenger messenger) {
        contentResolver = context.getContentResolver();
        channel = new MethodChannel(messenger, CHANNEL_NAME);
        channel.setMethodCallHandler(this);
    }

    void receive(Intent intent) {
        Uri bookUri = bookUriOf(intent);
        if (bookUri == null || wasRelaunchedFromRecents(intent)) {
            return;
        }
        waitingBookUri = bookUri;
        channel.invokeMethod(BOOK_OPENED_METHOD, null);
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        if (!TAKE_OPENED_BOOK_METHOD.equals(call.method)) {
            result.notImplemented();
            return;
        }
        Uri bookUri = waitingBookUri;
        waitingBookUri = null;
        if (bookUri == null) {
            result.success(null);
            return;
        }
        fileReader.execute(() -> sendBook(bookUri, result));
    }

    private void sendBook(Uri bookUri, MethodChannel.Result result) {
        try {
            Map<String, Object> openedBook = new HashMap<>();
            openedBook.put(NAME_KEY, displayNameOf(bookUri));
            openedBook.put(BYTES_KEY, bytesOf(bookUri));
            mainThread.post(() -> result.success(openedBook));
        } catch (IOException | RuntimeException readFailure) {
            mainThread.post(() -> result.error(READ_FAILED_CODE, readFailure.getMessage(), null));
        }
    }

    private static Uri bookUriOf(Intent intent) {
        if (intent == null) {
            return null;
        }
        if (Intent.ACTION_VIEW.equals(intent.getAction())) {
            return intent.getData();
        }
        if (Intent.ACTION_SEND.equals(intent.getAction())) {
            return sharedStreamOf(intent);
        }
        return null;
    }

    @SuppressWarnings("deprecation")
    private static Uri sharedStreamOf(Intent intent) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            return intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri.class);
        }
        return intent.getParcelableExtra(Intent.EXTRA_STREAM);
    }

    private static boolean wasRelaunchedFromRecents(Intent intent) {
        return (intent.getFlags() & Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0;
    }

    private String displayNameOf(Uri bookUri) {
        try (Cursor nameQuery = contentResolver.query(
            bookUri, new String[] {OpenableColumns.DISPLAY_NAME}, null, null, null)) {
            if (nameQuery != null && nameQuery.moveToFirst() && !nameQuery.isNull(0)) {
                return nameQuery.getString(0);
            }
        }
        String lastPathSegment = bookUri.getLastPathSegment();
        return lastPathSegment != null ? lastPathSegment : FALLBACK_FILE_NAME;
    }

    private byte[] bytesOf(Uri bookUri) throws IOException {
        try (InputStream bookStream = contentResolver.openInputStream(bookUri)) {
            if (bookStream == null) {
                throw new IOException("No content at " + bookUri);
            }
            ByteArrayOutputStream bookBytes = new ByteArrayOutputStream();
            byte[] readBuffer = new byte[READ_BUFFER_SIZE];
            int bytesRead;
            while ((bytesRead = bookStream.read(readBuffer)) != -1) {
                bookBytes.write(readBuffer, 0, bytesRead);
            }
            return bookBytes.toByteArray();
        }
    }
}
