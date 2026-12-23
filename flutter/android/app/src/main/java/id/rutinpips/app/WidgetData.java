package id.rutinpips.app;

import android.content.Context;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/** Isi widget yang disiapkan aplikasi untuk beberapa hari ke depan, dan perubahan saat dicentang dari layar utama. */
final class WidgetData {

    private static final String STORE = "widget";

    private WidgetData() {}

    /** Satu baris daftar. Jenis: s salat, h habit, t tugas, j jadwal. */
    static final class Row {

        final String id, title, note, kind;
        final double count, target, step;
        final long from; // boleh dicentang sejak waktu ini
        final String doneOn;

        Row(JSONArray row) throws JSONException {
            id = row.getString(0);
            title = row.getString(1);
            count = row.getDouble(2);
            target = row.getDouble(3);
            step = row.getDouble(4);
            note = row.getString(5);
            from = row.getLong(6);
            kind = row.getString(7);
            doneOn = row.optString(8);
        }

        boolean done() {
            return target > 0 && count >= target;
        }

        String detail() {
            return target > 1 ? (number(count) + " dari " + number(target) + " " + note).trim() : note;
        }

        private static String number(double value) {
            return value == Math.rint(value) ? String.valueOf((long) value) : String.valueOf(value).replace('.', ',');
        }
    }

    static String text(Context context) {
        return context.getSharedPreferences(STORE, Context.MODE_PRIVATE).getString("data", "{}");
    }

    static synchronized void save(Context context, String data) {
        context.getSharedPreferences(STORE, Context.MODE_PRIVATE).edit().putString("data", data).commit();
    }

    /** Baris hari itu dengan jenis tertentu, atau null jika aplikasinya perlu dibuka dulu. */
    static List<Row> rows(String data, LocalDate today, String kinds) {
        try {
            JSONObject rows = new JSONObject(data).optJSONObject("rows");
            JSONArray day = rows == null ? null : rows.optJSONArray(today.toString());
            if (day == null) return null;
            List<Row> list = new ArrayList<>();
            for (int i = 0; i < day.length(); i++) {
                Row row = new Row(day.getJSONArray(i));
                // Tugas terlambat yang selesai kemarin tidak ikut tampil lagi hari ini.
                if (kinds.contains(row.kind) && (row.doneOn.isEmpty() || row.doneOn.equals(today.toString()))) list.add(row);
            }
            return list;
        } catch (JSONException error) {
            return null;
        }
    }

    /** Aplikasi dikunci: daftarnya dikirim kosong supaya nama habit dan tugas tidak terlihat. */
    static boolean locked(String data) {
        try {
            JSONObject rows = new JSONObject(data).optJSONObject("rows");
            return rows != null && rows.length() == 0;
        } catch (JSONException error) {
            return false;
        }
    }

    /** Satu ketukan pada satu baris. Yang belum penuh bertambah satu langkah, yang sudah penuh dibatalkan. */
    static synchronized boolean tap(Context context, String id, String day, long now) {
        try {
            JSONObject data = new JSONObject(text(context)), rows = data.getJSONObject("rows");
            JSONArray list = rows.getJSONArray(day), line = null;
            for (int i = 0; i < list.length(); i++) if (id.equals(list.getJSONArray(i).getString(0))) line = list.getJSONArray(i);
            if (line == null) return false;
            Row row = new Row(line);
            if (row.target <= 0 || row.from > now) return false;
            double count = row.done() ? 0 : row.target > 1 ? row.count + row.step : 1;
            boolean full = count >= row.target;
            line.put(2, count);
            if (row.kind.equals("t")) {
                // Tugas yang terlambat ada di beberapa hari sekaligus.
                for (Iterator<String> keys = rows.keys(); keys.hasNext();) {
                    JSONArray other = rows.getJSONArray(keys.next());
                    for (int i = 0; i < other.length(); i++) if (id.equals(other.getJSONArray(i).getString(0))) other.getJSONArray(i).put(2, count).put(8, full ? day : "");
                }
            } else if (full != row.done()) {
                JSONArray total = data.getJSONObject("days").getJSONArray(day);
                total.put(0, Math.max(0, total.getInt(0) + (full ? 1 : -1)));
            }
            Reminders.count(context, id, day, count, full);
            save(context, data.toString());
            return true;
        } catch (JSONException error) {
            return false;
        }
    }
}
