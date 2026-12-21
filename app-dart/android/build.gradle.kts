allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

// Workaround para camera_android_camerax 0.7.4+5 con AGP 9 / Gradle 9.3.
//
// camera-core 1.6.1 expone androidx.concurrent.futures.CallbackToFutureAdapter
// en una anotacion de tipo (SurfaceRequest.mSurfaceRecreationCompleter), pero en
// su POM declara concurrent-futures con <scope>runtime</scope>. Resultado: la
// clase esta en el classpath de ejecucion y NO en el de compilacion, y javac
// corta con "Cannot attach type annotations ... class file for
// androidx.concurrent.futures.CallbackToFutureAdapter not found".
//
// Se agrega solo al plugin afectado y solo como compileOnly: en ejecucion la
// clase ya llega por camera-core, asi que no se suma nada al APK. La version es
// exactamente la que camera-core declara (1.1.0); subirla a mano seria cambiar
// una dependencia transitiva de androidx sin motivo.
//
// Se puede borrar cuando camera_android_camerax publique una version que declare
// la dependencia como api, o cuando camera-core cambie el scope.
subprojects {
    if (name == "camera_android_camerax") {
        afterEvaluate {
            dependencies.add(
                "compileOnly",
                "androidx.concurrent:concurrent-futures:1.1.0",
            )
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
