# Add project specific ProGuard rules here.
# By default, the flags in this file are appended to flags specified
# in /usr/local/Cellar/android-sdk/24.3.3/tools/proguard/proguard-android.txt
# You can edit the include path and order by changing the proguardFiles
# directive in build.gradle.

# React Native App Entrypoints, ViewManager & Fabric Annotations
-keep public class com.player.MainApplication { *; }
-keep public class com.player.MainActivity { *; }
-keep public class com.player.ReactVideoPlayerPackage { *; }
-keep public class com.player.ReactVideoPlayerManager { *; }
-keep class com.facebook.react.viewmanagers.VideoPlayerManager* { *; }
-keep @com.facebook.react.module.annotations.ReactModule class * { *; }
-keepclassmembers class * {
    @com.facebook.react.uimanager.annotations.ReactProp <methods>;
    @com.facebook.react.uimanager.annotations.ReactPropGroup <methods>;
}

# JNI & C++ Bridge (including anonymous JNI callback objects inside PlayerStateCoordinator)
-keepclasseswithmembernames class * {
    native <methods>;
}
-keep class com.player.core.PlayerStateCoordinator { *; }
-keep class com.player.core.PlayerStateCoordinator$* { *; }
-keep class com.player.core.PlaybackState { *; }
-keep class com.player.core.PlayerEngineBridge { *; }
-keep class com.player.core.PlayerStateObserver { *; }
