package id.rutinpips.app;

import android.content.Context;
import android.widget.RemoteViews;
import java.time.LocalDate;
import java.util.List;

/** Widget jadwal dan tugas hari ini. Tugasnya bisa dicentang, dan tombol tambah membuka isian baru di aplikasi. */
public class PlanWidget extends TodayWidget {

    @Override
    RemoteViews build(Context context, float width, float height) {
        LocalDate today = LocalDate.now();
        String data = WidgetData.text(context);
        List<WidgetData.Row> rows = WidgetData.rows(data, today, "jt");
        RemoteViews views = new RemoteViews(context.getPackageName(), R.layout.widget_plan);
        views.setOnClickPendingIntent(R.id.widget, open(context, "tasks"));
        views.setOnClickPendingIntent(R.id.plan_add, open(context, "tambah"));
        int agenda = 0, tasks = 0; // tugas yang belum selesai
        for (int i = 0; rows != null && i < rows.size(); i++) {
            if (rows.get(i).kind.equals("j")) agenda++;
            else if (!rows.get(i).done()) tasks++;
        }
        boolean none = rows == null || rows.isEmpty(), list = !none && height >= 100, locked = WidgetData.locked(data);
        String brief = locked ? "Aplikasi dikunci" : rows == null ? "Buka aplikasi dulu" : none ? "Hari ini kosong" : agenda == 0 && tasks == 0 ? "Semua selesai" : agenda == 0 ? tasks + " tugas" : tasks == 0 ? agenda + " jadwal" : agenda + " jadwal, " + tasks + " tugas";
        views.setTextViewText(R.id.plan_title, width >= 230 ? "Jadwal dan tugas" : "Rencana");
        views.setTextViewText(R.id.widget_date, height >= 100 ? date(today) : brief);
        views.setTextViewText(R.id.plan_empty, locked ? "Daftarnya disembunyikan karena aplikasi dikunci." : rows == null ? "Buka aplikasi untuk memuat rencana hari ini." : "Hari ini belum ada jadwal dan tugas.");
        show(views, R.id.plan_empty, none && height >= 100);
        show(views, R.id.widget_list, list);
        if (list) fill(context, views, "jt");
        return views;
    }
}
