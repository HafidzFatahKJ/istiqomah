package id.rutinpips.app;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/** Menerima alarm, tombol di notifikasi, dan kabar dari sistem (HP dinyalakan, aplikasi diperbarui, jam diubah). */
public class ReminderReceiver extends BroadcastReceiver {

    @Override
    public void onReceive(Context context, Intent intent) {
        String action = String.valueOf(intent.getAction());
        String id = intent.getStringExtra("id");
        switch (action) {
            case Reminders.DONE:
                Reminders.done(context, id);
                ReminderChannel.notifyDone();
                break;
            case Reminders.LATER:
                Reminders.later(context, id);
                break;
            case Reminders.KEEP:
                Reminders.keep(context, id);
                break;
            case Reminders.FIRE:
                Reminders.run(context, false);
                break;
            case Intent.ACTION_BOOT_COMPLETED:
            case Intent.ACTION_MY_PACKAGE_REPLACED:
                Reminders.run(context, true);
                break;
            case Intent.ACTION_TIME_CHANGED:
            case Intent.ACTION_TIMEZONE_CHANGED:
                Reminders.run(context, false);
                break;
            default:
        }
    }
}
