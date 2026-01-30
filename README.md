# Kanban-zig

Basic example of a kanban board in zig+htmx.

> Tested on `zig 0.15.2`

![screenshot](./screenshot.png)

Relies on two packages, as seen in `build.zig.zon`:

```zig
.dependencies = .{
        .httpz = .{
            .url = "git+https://github.com/karlseguin/http.zig?ref=master#9ef2ffe8d611ff2e1081e5cf39cb4632c145c5b9",
            .hash = "httpz-0.0.0-PNVzrIowBwAFr_kqBN1W4KBMC2Ofutasj2ZfNAIcfTzF",
        },
        .zqlite = .{
            .url = "git+https://github.com/karlseguin/zqlite.zig",
            .hash = "zqlite-0.0.0-RWLaY_y_mADh2LdbDrG_2HT2dBAcsAR8Jig_7-dOJd0B",
        },
    }
```
