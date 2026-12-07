# TrackerTrigger

A small World of Warcraft addon (Classic-style client) that automatically enables
the minimap tracking for **Minerals** or **Herbs** after you log in.

## Features

- Enables tracking automatically on login and `/reload`
- Works with English and German client names (Minerals / Mineralien, Herbs / Kräuter)
- Retries a few times if the tracking list is not ready yet
- Manual commands: `/mining` and `/herbs`

## Behavior

| Available         | Result                                             |
|-------------------|----------------------------------------------------|
| Herbs only        | Herbs tracking is enabled                          |
| Minerals only     | Minerals tracking is enabled                       |
| Both              | The `PREFERRED` entry is enabled, with a chat note |

Only one tracking type can be active at a time in the game, so both can never be
active together.

## Installation

1. Create the folder:
   `World of Warcraft\_forever_\Interface\AddOns\TrackerTrigger\`
2. Copy `TrackerTrigger.toc` and `TrackerTrigger.lua` into it.
3. Start the game and enable the addon in the AddOns list.

If the addon shows as "out of date", check the `## Interface:` number in the
`.toc` file against your client version, or enable "Load out-of-date AddOns".

## Configuration

Edit the top of `TrackerTrigger.lua`:

- `PREFERRED`: `"mining"` or `"herbs"`, used when both are available
- `MINING_KEYWORDS` / `HERB_KEYWORDS`: text matched against the tracking names
- `MAX_ATTEMPTS`, `RETRY_DELAY`, `START_DELAY`: timing of the retries

## Troubleshooting

List the tracking entries to see the exact names your client uses:

```
/run for i=1,GetNumTrackingTypes() do print(i, GetTrackingInfo(i)) end
```

If the names differ from the keywords, add them to the matching keyword list.

## Disclaimer

Tested only as a code sketch. The API may differ on private servers.
