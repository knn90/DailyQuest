source .github/timing/lib.sh
java -version; machine start
timed Gradle android ./gradlew --continue -Dorg.gradle.jvmargs=-Xmx2g testDebugUnitTest assembleDebug lintDebug
echo "COUNT | Gradle | $(find android -path '*test-results*' -name '*.xml' -exec grep -ho '<testcase ' {} + | wc -l) testcases"
machine end; tail -5 "$RUNNER_TEMP/Gradle.log"; du -sh ~/.gradle
exit $failed
