# Flutter's Gradle plugin adds its own keep rules for the embedding and plugins.
# Strip verbose/debug/info logging calls from release bytecode.
-assumenosideeffects class android.util.Log {
    public static int v(...);
    public static int d(...);
    public static int i(...);
}
