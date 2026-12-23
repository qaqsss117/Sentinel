
-keep class com.follow.clash.models.**{ *; }

# shared_preferences_android 2.5+ looks these up by name through JNI and ships no
# consumer rules, so R8 strips them and the app hangs on the splash screen.
-keep class io.flutter.plugins.sharedpreferences.** { *; }
