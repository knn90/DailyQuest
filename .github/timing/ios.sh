source .github/timing/lib.sh
derived="$HOME/Library/Caches/DailyQuest-sandcastle"
build() { local action=$1 scheme=$2; shift 2; xcodebuild "$action" "$@" -scheme "$scheme" -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath "$derived/$scheme"; }
xcodebuild -version; machine start
for path in ios/Packages/*/ ios/Features/*/; do
  name=$(basename "$path")
  [ -f "$path/Package.swift" ] && timed "$name" "$path" build test "$name"
done
timed DailyQuest ios build build DailyQuest -workspace DailyQuest.xcworkspace
machine end; du -sh "$derived"
exit $failed
