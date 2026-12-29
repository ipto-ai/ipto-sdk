plugins {
    kotlin("jvm") version "2.1.21"
    `java-library`
}

repositories { mavenCentral() }

kotlin { jvmToolchain(21) }

// Compile the shared CLI adapter directly; no published IPTO artifact needed.
sourceSets.named("main") { java.srcDir("../java/src/main/java") }

dependencies {
    api("com.fasterxml.jackson.core:jackson-databind:2.18.6")
    testImplementation(kotlin("test-junit5"))
    testImplementation("org.junit.jupiter:junit-jupiter:5.11.4")
    testRuntimeOnly("org.junit.platform:junit-platform-launcher:1.11.4")
}

tasks.test { useJUnitPlatform() }
