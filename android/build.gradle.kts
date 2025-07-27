buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // Required for Firebase
        classpath("com.google.gms:google-services:4.4.3")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Optional: Customize build directory if really needed
val newBuildDir = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.set(newBuildDir)

subprojects {
    val subBuildDir = newBuildDir.dir(project.name)
    layout.buildDirectory.set(subBuildDir)
}

// Ensure ':app' is evaluated before others (not always needed)
subprojects {
    evaluationDependsOn(":app")
}

// Clean task
tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
