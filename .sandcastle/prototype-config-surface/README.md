# PROTOTYPE: the config surface a project hands the AFK Loop

Throwaway. Answers #274: what does `.sandcastle/loop.config.ts` look like once the loop is the `afk-loop` package? Drafted against DailyQuest alone.

`afk-loop.ts` stands in for the package's exports (types only, nothing runs). Three takes on DailyQuest's config:

| File | Idea | Loop knows about |
|---|---|---|
| `a-values.config.ts` | plain values, loop ships the Xcode and Gradle Test runs | Xcode workspaces, schemes, package folders, Gradle tasks |
| `b-steps.config.ts` | a platform's Test run steps are project code | failure formats only |
| `c-presets.config.ts` | B's interface, plus loop-shipped factories that build a platform from values | both |

Check: `npx --prefix .sandcastle tsc --noEmit --strict --module nodenext --target es2022 --skipLibCheck .sandcastle/prototype-config-surface/*.ts`
