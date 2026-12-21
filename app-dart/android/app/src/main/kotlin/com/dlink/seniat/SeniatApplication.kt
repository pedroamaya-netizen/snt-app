package com.dlink.seniat

import android.app.Activity
import android.app.Application
import android.os.Bundle
import android.view.WindowManager

/**
 * Application de la app: solo existe para FLAG_SECURE (M8 de
 * docs/security-pendientes.md).
 *
 * FLAG_SECURE es por ventana, y no todas las pantallas son de MainActivity: la
 * prueba de vida de BCS (FaceVerifyActivity, con la cara en camara), el
 * WebView de url_launcher, el navegador de inappwebview y el dialogo de la
 * huella son actividades propias. Aplicarlo aca alcanza a todas las del
 * proceso, incluidas las de los SDK que no podemos modificar. Las Custom Tabs
 * corren en el proceso de Chrome y quedan fuera.
 *
 * El flavor decide con R.bool.secure_screen (ver build.gradle.kts): staging y
 * prod bloquean capturas, grabacion de pantalla y la miniatura de recientes.
 */
class SeniatApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        if (resources.getBoolean(R.bool.secure_screen)) {
            registerActivityLifecycleCallbacks(SecureScreenCallbacks)
        }
    }

    private object SecureScreenCallbacks : ActivityLifecycleCallbacks {
        // Antes del onCreate de la actividad (API 29+). En API 26-28 solo llega
        // onActivityCreated, que tambien alcanza: la ventana se agrega y dibuja
        // su primer cuadro recien despues de onResume.
        override fun onActivityPreCreated(activity: Activity, savedInstanceState: Bundle?) =
            secure(activity)

        override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) =
            secure(activity)

        // De nuevo al volver a primer plano, por si un SDK quito el flag de su
        // ventana. setFlags con el mismo valor no hace nada.
        override fun onActivityResumed(activity: Activity) = secure(activity)

        private fun secure(activity: Activity) = activity.window.setFlags(
            WindowManager.LayoutParams.FLAG_SECURE,
            WindowManager.LayoutParams.FLAG_SECURE,
        )

        override fun onActivityStarted(activity: Activity) = Unit
        override fun onActivityPaused(activity: Activity) = Unit
        override fun onActivityStopped(activity: Activity) = Unit
        override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) = Unit
        override fun onActivityDestroyed(activity: Activity) = Unit
    }
}
