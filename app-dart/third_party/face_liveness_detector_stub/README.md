# face_liveness_detector (stub)

Reemplaza a `face_liveness_detector` 0.2.11 por `dependency_overrides` en `pubspec.yaml`.

`apacuana_flutter` 0.7.1 lo declara y lo importa en `apacuana_notifier.dart`, pero su uso está comentado:
la fe de vida es la página web de Apacuana (`/register/fl-sdk/<sessionId>`) en un WebView. El paquete real
arrastra AWS Amplify (Face Liveness de Rekognition, Cognito) y LiteRT, que exigen *core library desugaring*
y duplican el namespace `org.tensorflow.lite.support`: con AGP 9 el APK no compila.

Se borra cuando Apacuana publique una versión que no lo traiga o que compile con AGP 9 (2026-11-19).
