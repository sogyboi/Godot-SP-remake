package com.godot.game;

import android.Manifest;
import android.app.AlarmManager;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.os.Build;

import androidx.core.app.ActivityCompat;
import androidx.core.app.NotificationCompat;
import androidx.core.content.ContextCompat;

import java.util.HashSet;
import java.util.Set;

public final class SpiritStoneNotificationBridge {
	private static final String PREFS_NAME = "spirit_stone_notifications";
	private static final String KEY_IDS = "scheduled_ids";
	private static final int REQUEST_NOTIFICATIONS = 1427;

	private static final String CHANNEL_SYSTEM = "spirit_stone_system";
	private static final String CHANNEL_DAILY = "spirit_stone_daily";
	private static final String CHANNEL_GUILD = "spirit_stone_guild";
	private static final String CHANNEL_BATTLE = "spirit_stone_battle";

	private static final String EXTRA_ID = "spirit_stone_notification_id";
	private static final String EXTRA_TITLE = "spirit_stone_notification_title";
	private static final String EXTRA_BODY = "spirit_stone_notification_body";
	private static final String EXTRA_CHANNEL = "spirit_stone_notification_channel";

	private SpiritStoneNotificationBridge() {
	}

	public static String requestPermission() {
		GodotApp activity = GodotApp.getInstance();
		if (activity == null) {
			return "missing_activity";
		}
		if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
			return "not_required";
		}
		if (ContextCompat.checkSelfPermission(activity, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED) {
			return "granted";
		}
		ActivityCompat.requestPermissions(activity, new String[] { Manifest.permission.POST_NOTIFICATIONS }, REQUEST_NOTIFICATIONS);
		return "requested";
	}

	public static String getPermissionState() {
		GodotApp activity = GodotApp.getInstance();
		if (activity == null) {
			return "missing_activity";
		}
		if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
			return "not_required";
		}
		return ContextCompat.checkSelfPermission(activity, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
				? "granted"
				: "denied";
	}

	public static boolean scheduleNotification(String id, String title, String body, long unixTime, String channel) {
		Context context = applicationContext();
		if (context == null || id == null || id.trim().isEmpty() || unixTime <= 0L) {
			return false;
		}
		ensureChannels(context);
		Intent intent = new Intent(context, SpiritStoneNotificationReceiver.class);
		intent.putExtra(EXTRA_ID, id);
		intent.putExtra(EXTRA_TITLE, title);
		intent.putExtra(EXTRA_BODY, body);
		intent.putExtra(EXTRA_CHANNEL, normalizeChannel(channel));
		PendingIntent pendingIntent = PendingIntent.getBroadcast(
				context,
				requestCodeFor(id),
				intent,
				PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
		);
		AlarmManager alarmManager = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
		if (alarmManager == null) {
			return false;
		}
		long triggerAtMillis = unixTime * 1000L;
		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
			alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent);
		} else {
			alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent);
		}
		storeScheduledNotification(context, id);
		return true;
	}

	public static void cancelNotification(String id) {
		Context context = applicationContext();
		if (context == null || id == null || id.trim().isEmpty()) {
			return;
		}
		Intent intent = new Intent(context, SpiritStoneNotificationReceiver.class);
		PendingIntent pendingIntent = PendingIntent.getBroadcast(
				context,
				requestCodeFor(id),
				intent,
				PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
		);
		AlarmManager alarmManager = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
		if (alarmManager != null) {
			alarmManager.cancel(pendingIntent);
		}
		NotificationManager notificationManager = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
		if (notificationManager != null) {
			notificationManager.cancel(id, requestCodeFor(id));
		}
		removeScheduledNotification(context, id);
	}

	public static void cancelNotificationsByPrefix(String prefix) {
		Context context = applicationContext();
		if (context == null || prefix == null || prefix.trim().isEmpty()) {
			return;
		}
		Set<String> ids = getScheduledIds(context);
		for (String id : ids) {
			if (id.startsWith(prefix)) {
				cancelNotification(id);
			}
		}
	}

	public static void cancelAllNotifications() {
		Context context = applicationContext();
		if (context == null) {
			return;
		}
		Set<String> ids = getScheduledIds(context);
		for (String id : ids) {
			cancelNotification(id);
		}
		NotificationManager notificationManager = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
		if (notificationManager != null) {
			notificationManager.cancelAll();
		}
		clearScheduledNotifications(context);
	}

	public static boolean showTestNotification() {
		Context context = applicationContext();
		if (context == null) {
			return false;
		}
		if ("denied".equals(getPermissionState())) {
			return false;
		}
		ensureChannels(context);
		showNotification(context, "push_test", "Spirit Stones", "Android local notifications are ready.", CHANNEL_SYSTEM);
		return true;
	}

	public static void ensureChannels(Context context) {
		if (context == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
			return;
		}
		NotificationManager notificationManager = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
		if (notificationManager == null) {
			return;
		}
		notificationManager.createNotificationChannel(new NotificationChannel(CHANNEL_SYSTEM, "System Reminders", NotificationManager.IMPORTANCE_DEFAULT));
		notificationManager.createNotificationChannel(new NotificationChannel(CHANNEL_DAILY, "Daily Reminders", NotificationManager.IMPORTANCE_DEFAULT));
		notificationManager.createNotificationChannel(new NotificationChannel(CHANNEL_GUILD, "Guild Reminders", NotificationManager.IMPORTANCE_DEFAULT));
		notificationManager.createNotificationChannel(new NotificationChannel(CHANNEL_BATTLE, "Battle Reminders", NotificationManager.IMPORTANCE_DEFAULT));
	}

	public static void deliverScheduledNotification(Context context, Intent intent) {
		if (context == null || intent == null) {
			return;
		}
		String id = valueOrFallback(intent.getStringExtra(EXTRA_ID), "push_generic");
		String title = valueOrFallback(intent.getStringExtra(EXTRA_TITLE), "Spirit Stones");
		String body = valueOrFallback(intent.getStringExtra(EXTRA_BODY), "A reminder is ready.");
		String channel = normalizeChannel(intent.getStringExtra(EXTRA_CHANNEL));
		ensureChannels(context);
		showNotification(context, id, title, body, channel);
		removeScheduledNotification(context, id);
	}

	private static Context applicationContext() {
		GodotApp activity = GodotApp.getInstance();
		return activity != null ? activity.getApplicationContext() : null;
	}

	private static void showNotification(Context context, String id, String title, String body, String channel) {
		NotificationManager notificationManager = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
		if (notificationManager == null) {
			return;
		}
		Intent launchIntent = context.getPackageManager().getLaunchIntentForPackage(context.getPackageName());
		PendingIntent contentIntent = null;
		if (launchIntent != null) {
			launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
			contentIntent = PendingIntent.getActivity(
					context,
					requestCodeFor(id + "_open"),
					launchIntent,
					PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
			);
		}
		NotificationCompat.Builder builder = new NotificationCompat.Builder(context, normalizeChannel(channel))
				.setSmallIcon(R.mipmap.icon)
				.setContentTitle(title)
				.setContentText(body)
				.setStyle(new NotificationCompat.BigTextStyle().bigText(body))
				.setPriority(NotificationCompat.PRIORITY_DEFAULT)
				.setAutoCancel(true);
		if (contentIntent != null) {
			builder.setContentIntent(contentIntent);
		}
		notificationManager.notify(id, requestCodeFor(id), builder.build());
	}

	private static SharedPreferences preferences(Context context) {
		return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
	}

	private static Set<String> getScheduledIds(Context context) {
		return new HashSet<>(preferences(context).getStringSet(KEY_IDS, new HashSet<>()));
	}

	private static void storeScheduledNotification(Context context, String id) {
		Set<String> ids = getScheduledIds(context);
		ids.add(id);
		preferences(context).edit().putStringSet(KEY_IDS, ids).apply();
	}

	private static void removeScheduledNotification(Context context, String id) {
		Set<String> ids = getScheduledIds(context);
		if (ids.remove(id)) {
			preferences(context).edit().putStringSet(KEY_IDS, ids).apply();
		}
	}

	private static void clearScheduledNotifications(Context context) {
		preferences(context).edit().putStringSet(KEY_IDS, new HashSet<>()).apply();
	}

	private static int requestCodeFor(String id) {
		return Math.abs(id.hashCode()) + 1;
	}

	private static String normalizeChannel(String channel) {
		String normalized = valueOrFallback(channel, CHANNEL_DAILY);
		switch (normalized) {
			case "system":
			case CHANNEL_SYSTEM:
				return CHANNEL_SYSTEM;
			case "guild":
			case CHANNEL_GUILD:
				return CHANNEL_GUILD;
			case "battle":
			case CHANNEL_BATTLE:
				return CHANNEL_BATTLE;
			case "daily":
			case CHANNEL_DAILY:
			default:
				return CHANNEL_DAILY;
		}
	}

	private static String valueOrFallback(String value, String fallback) {
		return value == null || value.trim().isEmpty() ? fallback : value;
	}
}
