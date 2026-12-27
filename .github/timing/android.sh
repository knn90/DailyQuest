source .github/timing/lib.sh
java -version; machine start
timed Gradle android ./gradlew --continue -Dorg.gradle.jvmargs=-Xmx2g testDebugUnitTest assembleDebug lintDebug
machine end; tail -5 "$RUNNER_TEMP/Gradle.log"; du -sh ~/.gradle
exit $failed
