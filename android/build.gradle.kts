plugins {
    id("com.android.library")
}

group = "io.github.deeplinkx.android"
version = "2.0.0"

android {
    namespace = "io.github.deeplinkx.android"
    compileSdk = 36
    defaultConfig { minSdk = 24 }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}
