# Context Map

## Contexts

- [DailyQuest](./CONTEXT.md): the habit-tracking product: habits, schedules, the Today screen
- [AFK Loop](./.sandcastle/CONTEXT.md): the Sandcastle loop that works `ready-for-agent` issues in Docker and tests them on the Mac host

## Relationships

- **AFK Loop → DailyQuest**: the loop's agents change DailyQuest code; they write it in DailyQuest's language, never the loop's
