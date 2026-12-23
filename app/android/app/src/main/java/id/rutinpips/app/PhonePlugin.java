package id.rutinpips.app;

import android.os.Build;
import android.view.WindowManager;
import androidx.annotation.NonNull;
import androidx.biometric.BiometricManager;
import androidx.biometric.BiometricPrompt;
import androidx.core.content.ContextCompat;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

/** Kunci aplikasi dan data untuk widget layar utama. */
@CapacitorPlugin(name = "Phone")
public class PhonePlugin extends Plugin {

    // Sidik jari atau wajah, dengan PIN atau pola HP sebagai cadangan.
    private static final int WAYS = BiometricManager.Authenticators.BIOMETRIC_WEAK | BiometricManager.Authenticators.DEVICE_CREDENTIAL;

    /** Hasil: "ok", "no" jika dibatalkan, atau "none" jika HP tidak memakai kunci layar. */
    @PluginMethod
    public void verify(PluginCall call) {
        int state = BiometricManager.from(getContext()).canAuthenticate(WAYS);
        if (state == BiometricManager.BIOMETRIC_ERROR_NONE_ENROLLED || state == BiometricManager.BIOMETRIC_ERROR_NO_HARDWARE) {
            finish(call, "none");
            return;
        }
        getActivity().runOnUiThread(() -> {
            try {
                BiometricPrompt prompt = new BiometricPrompt(getActivity(), ContextCompat.getMainExecutor(getContext()), new BiometricPrompt.AuthenticationCallback() {
                    @Override
                    public void onAuthenticationSucceeded(@NonNull BiometricPrompt.AuthenticationResult result) {
                        finish(call, "ok");
                    }

                    @Override
                    public void onAuthenticationError(int code, @NonNull CharSequence message) {
                        finish(call, code == BiometricPrompt.ERROR_NO_DEVICE_CREDENTIAL ? "none" : "no");
                    }
                });
                prompt.authenticate(new BiometricPrompt.PromptInfo.Builder().setTitle("Buka Istiqomah").setSubtitle("Gunakan sidik jari, wajah, atau kunci layar HP").setAllowedAuthenticators(WAYS).build());
            } catch (RuntimeException error) {
                finish(call, "no");
            }
        });
    }

    private void finish(PluginCall call, String result) {
        call.resolve(new JSObject().put("result", result));
    }

    /** Menyembunyikan isi aplikasi dari daftar aplikasi terakhir. */
    @PluginMethod
    public void hide(PluginCall call) {
        boolean on = Boolean.TRUE.equals(call.getBoolean("on", false));
        getActivity().runOnUiThread(() -> {
            if (Build.VERSION.SDK_INT >= 33) getActivity().setRecentsScreenshotEnabled(!on);
            else if (on) getActivity().getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
            else getActivity().getWindow().clearFlags(WindowManager.LayoutParams.FLAG_SECURE);
            call.resolve();
        });
    }

    @PluginMethod
    public void widget(PluginCall call) {
        TodayWidget.save(getContext(), call.getString("data", "{}"));
        call.resolve();
    }
}
