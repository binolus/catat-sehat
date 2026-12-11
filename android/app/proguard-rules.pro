# Keep Google ML Kit Text Recognition (offline bundled Latin model)
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_common.** { *; }
-keep class com.google.android.libraries.vision.visionkit.** { *; }
-dontwarn com.google.mlkit.**
-dontwarn com.google.android.gms.**

# Keep Android Health Connect client classes
-keep class androidx.health.connect.** { *; }
-dontwarn androidx.health.connect.**

# Keep Catat Sehat AppWidget & native bridges
-keep class id.catatsehat.catat_sehat.** { *; }
