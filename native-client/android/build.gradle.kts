allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val sharedBuildDirectory = rootProject.layout.projectDirectory.dir("../../build")
rootProject.layout.buildDirectory.value(sharedBuildDirectory)

subprojects {
    project.layout.buildDirectory.value(sharedBuildDirectory.dir(project.name))
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
