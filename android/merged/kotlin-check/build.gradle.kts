plugins { kotlin("jvm") version "2.0.21" }
dependencies { compileOnly("com.google.android:android:4.1.1.4") }
sourceSets { main { kotlin.srcDirs("../library/src/main/kotlin", "stub") } }
