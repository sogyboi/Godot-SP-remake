package com.godot.game;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public final class SpiritStoneNotificationReceiver extends BroadcastReceiver {
	@Override
	public void onReceive(Context context, Intent intent) {
		SpiritStoneNotificationBridge.deliverScheduledNotification(context, intent);
	}
}
