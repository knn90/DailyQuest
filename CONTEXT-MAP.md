# Context Map

## Contexts

- [DailyQuest](./CONTEXT.md): the habit-tracking product: habits, schedules, the Today screen
- [AFK Loop](./.sandcastle/CONTEXT.md) (planned, #169): the Sandcastle loop that works `ready-for-agent` issues in Docker and tests them on the Mac host

## Relationships

- **AFK Loop → DailyQuest**: the loop's agents change DailyQuest code, written in DailyQuest's language
