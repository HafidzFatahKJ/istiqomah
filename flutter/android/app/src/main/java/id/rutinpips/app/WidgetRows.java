package id.rutinpips.app;

import android.content.Context;
import android.content.Intent;
import android.view.View;
import android.widget.RemoteViews;
import android.widget.RemoteViewsService;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/** Daftar yang bisa digulir di dalam widget. */
public class WidgetRows extends RemoteViewsService {

    @Override
    public RemoteViewsFactory onGetViewFactory(Intent intent) {
        return new Factory(getApplicationContext(), intent.getStringExtra("kinds"));
    }

    static final class Factory implements RemoteViewsFactory {

        private final Context context;
        private final String kinds;
        private List<WidgetData.Row> rows = new ArrayList<>();
        private String day = "";

        Factory(Context context, String kinds) {
            this.context = context;
            this.kinds = kinds;
        }

        @Override
        public void onCreate() {}

        @Override
        public void onDataSetChanged() {
            LocalDate today = LocalDate.now();
            List<WidgetData.Row> found = WidgetData.rows(WidgetData.text(context), today, kinds);
            day = today.toString();
            rows = found == null ? new ArrayList<>() : found;
        }

        @Override
        public RemoteViews getViewAt(int position) {
            RemoteViews view = new RemoteViews(context.getPackageName(), R.layout.widget_row);
            if (position >= rows.size()) return view;
            WidgetData.Row row = rows.get(position);
            boolean agenda = row.kind.equals("j"), done = row.done();
            String detail = row.detail();
            view.setTextViewText(R.id.row_title, row.title);
            TodayWidget.color(context, view, R.id.row_title, done ? R.color.widget_soft : R.color.widget_ink);
            view.setTextViewText(R.id.row_note, detail);
            view.setViewVisibility(R.id.row_note, detail.isEmpty() ? View.GONE : View.VISIBLE);
            view.setImageViewResource(R.id.row_check, agenda ? R.drawable.widget_time : done ? R.drawable.widget_check_on : R.drawable.widget_check_off);
            view.setContentDescription(R.id.row_check, agenda ? "Jadwal" : done ? "Selesai" : "Belum selesai");
            view.setViewVisibility(R.id.row_step, row.target > 1 && !done ? View.VISIBLE : View.GONE);
            // Selalu diisi: layar utama memakai ulang baris lama, jadi baris jadwal tanpa isi akan mencentang tugas sebelumnya.
            view.setOnClickFillInIntent(R.id.row, agenda ? new Intent() : new Intent().putExtra("id", row.id).putExtra("day", day));
            return view;
        }

        @Override
        public int getCount() {
            return rows.size();
        }

        @Override
        public RemoteViews getLoadingView() {
            return new RemoteViews(context.getPackageName(), R.layout.widget_row);
        }

        @Override
        public int getViewTypeCount() {
            return 1;
        }

        @Override
        public long getItemId(int position) {
            return position < rows.size() ? rows.get(position).id.hashCode() : position;
        }

        @Override
        public boolean hasStableIds() {
            return true;
        }

        @Override
        public void onDestroy() {}
    }
}
