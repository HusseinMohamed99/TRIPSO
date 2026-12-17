# TRIPSO release R8 rules. Referenced from android/app/build.gradle.kts;
# the file was missing, which AGP 9 treats as a hard error.

# Flutter embedding and plugin registrant
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# Firebase / Google Play services
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# ML Kit
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# Sentry
-keep class io.sentry.** { *; }
-dontwarn io.sentry.**
-keepattributes SourceFile,LineNumberTable

# Kotlin coroutines / metadata
-keepattributes *Annotation*
-keepclassmembers class ** {
    @org.jetbrains.annotations.NotNull *;
}
-dontwarn org.jetbrains.**
-dontwarn kotlin.**

# WorkManager
-keep class androidx.work.** { *; }
-dontwarn androidx.work.**
