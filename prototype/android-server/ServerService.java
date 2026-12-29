package io.github.randomboygh.cloeverden;

import android.Manifest;
import android.app.Activity;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ServiceInfo;
import android.net.wifi.WifiManager;
import android.os.BatteryManager;
import android.os.Build;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.IBinder;
import android.os.PowerManager;
import android.util.Log;

import org.godotengine.godot.Godot;
import org.godotengine.godot.GodotLib;

import java.io.File;
import java.util.concurrent.atomic.AtomicBoolean;

/**
 * Keeps a server made in the game running while the app is in the background: a foreground service, so the system leaves
 * the process alone, and, while the game is away, steps of the engine.
 *
 * In the background Godot's render thread, which runs the main loop, draws no frames and waits, but still runs what is
 * queued on it. So the service queues a step of the engine there TICKS times a second. The game turns drawing off
 * (RenderingServer.render_loop_enabled) before it says it is away: there is no surface to draw on.
 *
 * Called from GDScript by JavaClassWrapper (src/client/net/keep_server.gd).
 */
public class ServerService extends Service {
	private static final String TAG = "CloeverdenServer";
	private static final String CHANNEL = "server";
	private static final String STOP = "stop";
	private static final int ID = 1;
	private static final int TICKS = 20;

	private static volatile boolean away = false;
	private static volatile boolean stopAsked = false;
	private static volatile String failed = "";

	private final AtomicBoolean queued = new AtomicBoolean(false);
	private HandlerThread thread;
	private Handler handler;
	private PowerManager.WakeLock wake;
	private WifiManager.WifiLock wifi;

	/** Starts the service; only while the app is in front (Android 12+). "" or why it did not start. */
	public static String begin(Activity activity, String title, String text, String stop) {
		failed = "";
		stopAsked = false;
		away = false;
		if (Build.VERSION.SDK_INT >= 33
				&& activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
			// Without it the service runs all the same, only its notification is not shown.
			activity.runOnUiThread(() -> activity.requestPermissions(new String[] { Manifest.permission.POST_NOTIFICATIONS }, 7701));
		}
		Intent i = new Intent(activity, ServerService.class).putExtra("title", title).putExtra("text", text).putExtra("stop", stop);
		try {
			if (Build.VERSION.SDK_INT >= 26) {
				activity.startForegroundService(i);
			} else {
				activity.startService(i);
			}
		} catch (RuntimeException e) {
			failed = e.toString();
		}
		return failed;
	}

	public static void end(Context context) {
		away = false;
		context.stopService(new Intent(context, ServerService.class));
	}

	public static void setAway(boolean on) {
		away = on;
	}

	/** The player pressed «Stop» in the notification. */
	public static boolean stopAsked() {
		return stopAsked;
	}

	public static String failed() {
		return failed;
	}

	/** The battery's charge in %, and "!" after it while it is being charged, for the log. */
	public static String battery(Context context) {
		BatteryManager b = (BatteryManager) context.getSystemService(BATTERY_SERVICE);
		return b.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) + "%" + (b.isCharging() ? "!" : "");
	}

	/**
	 * The path of the program `name` among the APK's native libraries, the only place an app may run one from (Android
	 * 10+), "" when it is not there. Asked here: Godot's FileAccess on Android does not see that folder.
	 */
	public static String program(Context context, String name) {
		File f = new File(context.getApplicationInfo().nativeLibraryDir, name);
		return f.canExecute() ? f.getAbsolutePath() : "";
	}

	@Override
	public void onCreate() {
		super.onCreate();
		// The processor sleeps with the screen off, and Wi-Fi goes into power saving, unless told not to.
		wake = ((PowerManager) getSystemService(POWER_SERVICE)).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "cloeverden:server");
		wake.setReferenceCounted(false);
		wake.acquire();
		wifi = ((WifiManager) getApplicationContext().getSystemService(WIFI_SERVICE))
				.createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF, "cloeverden:server");
		wifi.setReferenceCounted(false);
		wifi.acquire();
		thread = new HandlerThread("server-steps");
		thread.start();
		handler = new Handler(thread.getLooper());
		handler.post(this::tick);
	}

	private void tick() {
		handler.postDelayed(this::tick, 1000 / TICKS);
		if (!away || !queued.compareAndSet(false, true)) {
			return;
		}
		Godot.getInstance(getApplicationContext()).runOnRenderThread(() -> {
			queued.set(false);
			// Asked again: the game may be back by now, and its frames draw by themselves.
			if (away) {
				GodotLib.step();
			}
		});
	}

	@Override
	public int onStartCommand(Intent intent, int flags, int startId) {
		if (intent != null && STOP.equals(intent.getAction())) {
			stopAsked = true;
			return START_NOT_STICKY;
		}
		try {
			show(intent);
		} catch (RuntimeException e) {
			Log.e(TAG, "not in the foreground", e);
			failed = e.toString();
			stopSelf();
		}
		// Not started again by the system: a new process would have the service and no game.
		return START_NOT_STICKY;
	}

	private void show(Intent intent) {
		Notification.Builder b;
		if (Build.VERSION.SDK_INT >= 26) {
			NotificationManager all = getSystemService(NotificationManager.class);
			all.createNotificationChannel(new NotificationChannel(CHANNEL, text(intent, "title"), NotificationManager.IMPORTANCE_LOW));
			b = new Notification.Builder(this, CHANNEL);
		} else {
			b = new Notification.Builder(this);
		}
		PendingIntent open = PendingIntent.getActivity(this, 0,
				getPackageManager().getLaunchIntentForPackage(getPackageName()), PendingIntent.FLAG_IMMUTABLE);
		PendingIntent stop = PendingIntent.getService(this, 1,
				new Intent(this, ServerService.class).setAction(STOP), PendingIntent.FLAG_IMMUTABLE);
		b.setContentTitle(text(intent, "title")).setContentText(text(intent, "text"))
				.setSmallIcon(android.R.drawable.stat_sys_upload_done).setOngoing(true).setContentIntent(open)
				.addAction(new Notification.Action.Builder(null, text(intent, "stop"), stop).build());
		if (Build.VERSION.SDK_INT >= 34) {
			startForeground(ID, b.build(), ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE);
		} else {
			startForeground(ID, b.build());
		}
	}

	private static String text(Intent intent, String key) {
		String s = intent == null ? null : intent.getStringExtra(key);
		return s == null ? "" : s;
	}

	/** The app was swiped away from the recent ones: its activity goes, and the engine with it. */
	@Override
	public void onTaskRemoved(Intent root) {
		stopSelf();
	}

	@Override
	public void onDestroy() {
		away = false;
		if (thread != null) {
			thread.quit();
		}
		if (wake != null) {
			wake.release();
		}
		if (wifi != null) {
			wifi.release();
		}
		super.onDestroy();
	}

	@Override
	public IBinder onBind(Intent intent) {
		return null;
	}
}
