# Room generates database implementations (e.g. androidx.work.impl.WorkDatabase_Impl)
# that WorkManager instantiates via reflection. Without these keeps R8 strips the
# generated constructors in release builds, so the app crashes on startup with
# "Failed to create an instance of androidx.work.impl.WorkDatabase".
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class * extends androidx.work.impl.WorkDatabase { *; }
-keep class * extends androidx.work.ListenableWorker { public <init>(...); }
