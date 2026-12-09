// Build log data: Steps 1–99 and their checkpoints
// Loaded by index.html, in order; each file adds its entries to window.STEPS.
window.STEPS = (window.STEPS || []).concat([
  {
    n: 1,
    date: "7 Dec 2026",
    title: "Empty Godot 4 project for Windows at 1920×1080",
    changed: [
      "Created the project, named Ctrl-Alt-Destroy, using Godot's Forward+ renderer.",
      "Base window size 1920×1080, windowed and resizable. Content scales with the window.",
      "Added a Windows Desktop export preset (64-bit), building to build/windows/Ctrl-Alt-Destroy.exe.",
      "No scenes, scripts or gameplay: the project is intentionally empty."
    ],
    files: [
      [
        "project.godot",
        "new"
      ],
      [
        "export_presets.cfg",
        "new"
      ],
      [
        ".gitignore",
        "new"
      ],
      [
        ".gitattributes",
        "new"
      ]
    ],
    tests: [
      "Opened the project in Godot 4.7.2 without a window: loaded with no errors.",
      "Asked the engine to read back its settings: name Ctrl-Alt-Destroy, 1920 × 1080, forward_plus."
    ],
    verify: [
      "In Godot, choose Import and select project.godot in the Ctrl-Alt-Destroy folder.",
      "Project → Project Settings → Display → Window: width 1920, height 1080, stretch mode canvas_items.",
      "Project → Export: the Windows Desktop preset is listed."
    ],
    note: "Windows export templates aren't installed yet, so building an .exe needs them first (Editor → Manage Export Templates)."
  },
  {
    n: 2,
    date: "7 Dec 2026",
    title: "Full-screen dark charcoal background",
    changed: [
      "Added the app's first scene, Main, and made it the scene that runs when you press Play.",
      "Main holds one full-screen ColorRect called Background, coloured charcoal #212225. It stretches with the window and ignores mouse clicks.",
      "The colour lives in the scene, so you can change it in Godot's Inspector without touching code.",
      "Changed the window's stretch aspect from keep to expand. With keep, any window that isn't 16:9 showed black bars at the edges instead of charcoal."
    ],
    files: [
      [
        "scenes/main.tscn",
        "new"
      ],
      [
        "project.godot",
        "edited"
      ]
    ],
    tests: [
      "Ran the app at 1920 × 1080 and captured a frame: corners and centre are all #212225.",
      "Resized a real window to 16:9, 16:10, ultrawide and near-square: the background fills the whole window every time.",
      "Reopened the project in Godot: no errors or warnings."
    ],
    verify: [
      "Open the project in Godot and press Play (F5). The window should be solid dark charcoal.",
      "Drag the window's edges to any shape: the charcoal should fill it with no black bars.",
      "Open scenes/main.tscn, select Background, and change Color in the Inspector to try another shade."
    ]
  },
  {
    n: 3,
    date: "7 Dec 2026",
    title: "Thin horizontal header across the top",
    changed: [
      "Added a Header panel to the Main scene, pinned to the top edge and stretching across the full width.",
      "It is 36 px tall, a slightly lighter charcoal (#2b2d31) than the background, with a 1 px divider line (#3d4046) along its bottom edge.",
      "The header is empty and ignores mouse clicks. Its height and colours are set in the scene, so you can change them in the Inspector without code."
    ],
    files: [
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Captured a frame at 1920 × 1080: rows 0–34 are the header colour, row 35 is the divider, row 36 and below are the background.",
      "Resized a real window to 16:9, 16:10, ultrawide and near-square: the header stays at the top, 36 px tall, spanning the full width each time.",
      "Reopened the project in Godot: no errors or warnings."
    ],
    verify: [
      "Press Play (F5) in Godot: a thin, slightly lighter bar runs across the top of the charcoal screen.",
      "Resize the window: the bar always spans edge to edge and keeps the same thickness.",
      "In scenes/main.tscn, select Header: Layout → Size changes its height; Theme Overrides → Styles → Panel changes its colour and divider."
    ]
  },
  {
    n: 4,
    date: "7 Dec 2026",
    title: "Green EXTINCTION OS title, upper left",
    changed: [
      "Added a Title label inside the header reading EXTINCTION OS.",
      "Bold 16 px text in green #4ade80, using the Segoe UI system font (Arial as a fallback), 16 px in from the left and centred in the header's height.",
      "Text, colour, size and font are all set in the scene, so you can change them in the Inspector without code.",
      "Only the title was added. The icon, version number and ONLINE status in the reference image were left out."
    ],
    files: [
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Read the label back from the running app: text EXTINCTION OS, colour #4ade80, 16 px, Segoe UI bold.",
      "Captured a frame at 1920 × 1080: the green text sits at x 17–136, y 13–23, inside the 36 px header.",
      "Resized a real window to 16:9, ultrawide and near-square: the title stays in the upper-left corner, inside the header.",
      "Reopened the project in Godot: no errors or warnings."
    ],
    verify: [
      "Press Play (F5): EXTINCTION OS appears in green at the left end of the header.",
      "Resize the window: the title stays pinned to the upper-left corner.",
      "In scenes/main.tscn, select Header → Title to edit its text, colour (Theme Overrides → Colors) or size (Theme Overrides → Font Sizes)."
    ]
  },
  {
    n: 5,
    date: "7 Dec 2026",
    title: "Empty resource bar beneath the header",
    changed: [
      "Added a ResourceBar panel directly under the header, stretching across the full width.",
      "It is 40 px tall (y 36–76), in #26282c, a shade between the header and the background, with the same 1 px divider line along its bottom.",
      "It is empty, with no resources or text, and ignores mouse clicks. Height and colours are set in the scene and can be changed in the Inspector.",
      "It is positioned by offset, so if the header's height changes, the bar's Top offset needs to change to match."
    ],
    files: [
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Captured a frame at 1920 × 1080: header to y 35, resource bar y 36–75 with its divider on y 75, background from y 76.",
      "Resized a real window to 16:9, ultrawide and near-square: the bar always starts exactly at the header's bottom edge and spans the full width.",
      "Confirmed the bar has no children (empty) and the EXTINCTION OS title is unchanged.",
      "Reopened the project in Godot: no errors or warnings."
    ],
    verify: [
      "Press Play (F5): a second, empty strip sits directly under the header, a little darker than it.",
      "Resize the window: the strip stays under the header and spans edge to edge.",
      "In scenes/main.tscn, select ResourceBar: Layout → Transform sets its position and height; Theme Overrides → Styles → Panel sets its colour."
    ]
  },
  {
    n: 6,
    date: "7 Dec 2026",
    title: "Empty display area in the centre",
    changed: [
      "Added a DisplayArea panel that fills the screen below the resource bar, with a 24 px margin on every side.",
      "At 1920 × 1080 it is 1872 × 956 px (about 86% of the screen), running from y 100 to y 1056.",
      "It is a slightly darker inset (#191a1d) with a 1 px border (#3d4046) and 4 px rounded corners.",
      "It is empty and ignores mouse clicks. Margins and colours are set in the scene and can be changed in the Inspector.",
      "Its 100 px top margin assumes the header and resource bar stay 76 px tall in total."
    ],
    files: [
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Captured a frame at 1920 × 1080: border on x 24 and x 1895, y 100 and y 1055, empty #191a1d inside, background outside.",
      "Resized a real window to 16:9, ultrawide and near-square: the area keeps a 24 px gap below the bar and 24 px margins left, right and bottom, stays centred, and covers 86–91% of the screen.",
      "Confirmed the area has no children (empty) and the background, header, title and resource bar are unchanged."
    ],
    verify: [
      "In the open Godot editor, click Reload on the files-changed prompt, then press Play (F5).",
      "A large, slightly darker rectangle with a thin border should fill the screen under the resource bar.",
      "Resize the window: the rectangle grows and shrinks with it, keeping even margins.",
      "In scenes/main.tscn, select DisplayArea: Layout → Transform sets its margins; Theme Overrides → Styles → Panel sets its colour, border and corners."
    ]
  },
  {
    n: 7,
    date: "7 Dec 2026",
    title: "Narrow information panel right of the display",
    changed: [
      "Added an InfoPanel pinned to the right edge: a fixed 320 px wide, 24 px from the right, with the same top and bottom as the display area.",
      "Narrowed the display area's right edge from 24 px to 360 px in, leaving a 16 px gap before the panel. At 1920 × 1080 the display is now 1536 × 956.",
      "The panel shares the display area's style (dark inset, thin border, rounded corners), so changing that style changes both.",
      "It is empty and ignores mouse clicks. Width and margins are set in the scene and can be changed in the Inspector."
    ],
    files: [
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Captured a frame at 1920 × 1080 and read across the middle row: display border at x 24 and 1559, 16 px gap, panel border at x 1576 and 1895, background at the edges.",
      "Resized a real window to 16:9, ultrawide and near-square: the panel stays 320 px wide on the right, tops and bottoms line up with the display, gaps stay 16 px and 24 px, and the display takes the extra space.",
      "Confirmed the panel is empty and the background, header, title and resource bar are unchanged."
    ],
    verify: [
      "In the open Godot editor, click Reload on the files-changed prompt, then press Play (F5).",
      "A tall, narrow panel should sit on the right, beside a slightly narrower central display.",
      "Resize the window: the panel keeps its width while the display grows or shrinks.",
      "In scenes/main.tscn, select InfoPanel: Layout → Transform sets its width and margins. If you change its width, change DisplayArea's Right offset to match."
    ]
  },
  {
    n: 8,
    date: "7 Dec 2026",
    title: "Terminal output panel below the display",
    changed: [
      "Added a TerminalPanel pinned to the bottom, under the central display: a fixed 220 px tall, 24 px from the bottom, lined up with the display's left and right edges.",
      "Raised the display area's bottom edge from 24 px to 260 px up, leaving a 16 px gap above the terminal. At 1920 × 1080 the display is now 1536 × 720.",
      "The terminal uses its own darker style (#121315) so it reads as a separate output area, with the same thin border and rounded corners.",
      "It is an empty panel: no text, scrolling or terminal behaviour yet. It ignores mouse clicks. The information panel on the right still runs the full height."
    ],
    files: [
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Captured a frame at 1920 × 1080 and read down a column: display y 100–819, 16 px gap, terminal y 836–1055 in #121315, background below.",
      "Resized a real window to 16:9, ultrawide and near-square: the terminal stays 220 px tall with matching left and right edges, the 16 px gap and 24 px bottom margin hold, and the display absorbs the extra height.",
      "Confirmed the information panel still runs from the display's top to the terminal's bottom, and the earlier elements are unchanged."
    ],
    verify: [
      "In the open Godot editor, click Reload on the files-changed prompt, then press Play (F5).",
      "A darker, wide panel should sit under the central display, with the information panel still running full height on the right.",
      "Resize the window: the terminal keeps its height while the display grows or shrinks.",
      "In scenes/main.tscn, select TerminalPanel: Layout → Transform sets its height. If you change it, change DisplayArea's Bottom offset by the same amount."
    ]
  },
  {
    n: 9,
    date: "7 Dec 2026",
    title: "Four navigation buttons along the bottom",
    changed: [
      "Added a NavBar row across the full bottom of the screen: 48 px tall, 24 px from the edges, holding four buttons labelled World, AI Lab, Systems and Intel.",
      "The buttons share the width equally (459 px each at 1920 × 1080) with 12 px between them, and resize with the window.",
      "Styled to match the app: dark grey with a thin border, text and border turn green on hover, a dark green fill while pressed, and a green outline when focused with the keyboard.",
      "Moved the display, terminal and information panel up 64 px to make room. The terminal stays 220 px tall, so the display is now 1536 × 656 at 1920 × 1080.",
      "The buttons can be clicked but do nothing yet: no screens or switching were added.",
      "All button colours, font and spacing live in one Theme on NavBar, so they can be changed in one place."
    ],
    files: [
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Read the buttons back from the running app: World, AI Lab, Systems, Intel, in that order.",
      "Resized a real window to 16:9, ultrawide and near-square: the bar keeps 24 px margins, the four buttons stay equal width (within 1 px) and 48 px tall, and all 16 px gaps hold.",
      "Simulated a mouse click on the centre of each button: all four registered as pressed.",
      "Captured a frame at 1920 × 1080: terminal ends at y 991, 16 px gap, buttons from y 1008 to 1055, 24 px of background below."
    ],
    verify: [
      "In the open Godot editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Four buttons, World, AI Lab, Systems and Intel, should run along the bottom of the window.",
      "Hover over each: the text and border should turn green. Click one: it briefly fills dark green. Nothing else happens yet.",
      "In scenes/main.tscn, select NavBar → Theme to change all four buttons' look at once, or a single button to change its label."
    ]
  },
  {
    n: 10,
    date: "7 Dec 2026",
    title: "Navigation buttons switch the central display",
    changed: [
      "Added four empty views inside the central display: WorldView, AILabView, SystemsView and IntelView. Only one is visible at a time.",
      "Each view shows only a dim label with its name, centred, so you can tell which one is open. There is no other content.",
      "Clicking a navigation button shows its view. The button for the open view stays highlighted in green, and clicking it again keeps it open.",
      "The app starts on World. The starting view is a setting on DisplayArea (Default View).",
      "Each button names its view in its Metadata (view), so the pairing can be changed in the Inspector.",
      "The switching code is a small UI-only script, scripts/ui/view_switcher.gd, attached to DisplayArea. No game logic was added."
    ],
    files: [
      [
        "scripts/ui/view_switcher.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Checked the new script for errors: none.",
      "On start, only WorldView is visible and only the World button is lit.",
      "Simulated mouse clicks on AI Lab, Systems, Intel, World, then World again: each time exactly one view was visible, it was the matching one, and only its button was lit.",
      "Captured a frame after each click: the display's label and the lit button changed together."
    ],
    verify: [
      "In the open Godot editor, click Reload on the files-changed prompt, then press Play (F5).",
      "The app opens on World: the display shows a dim 'World' and the World button is green.",
      "Click AI Lab, Systems and Intel in turn: the display's label changes and the clicked button stays green.",
      "In scenes/main.tscn, select DisplayArea to change Default View, or a button's Metadata → view to change which view it opens."
    ]
  },
  {
    n: 11,
    date: "7 Dec 2026",
    title: "Shared interface theme",
    changed: [
      "Created one shared theme file, themes/extinction_theme.tres, applied to the whole app from the Main node.",
      "Dark backgrounds: named styles for the background, header, resource bar, standard panels and the terminal.",
      "Green terminal text: a TerminalText label style and the default for rich text, both green #4ade80 in a monospace font (Cascadia Mono, falling back to Consolas).",
      "Amber warnings: WarningText (#f5a524) and a WarningPanel with a dark amber fill and amber border.",
      "Red critical alerts: CriticalText (#ef4444) and a CriticalPanel with a dark red fill and red border.",
      "Also holds the button styles, title and placeholder text, and a Palette of named colours (terminal_green, warning_amber, critical_red and others) for future code to read.",
      "Moved every existing element off its own private styling onto the shared theme. The background became a Panel so the theme controls it too. Nothing looks different.",
      "No warnings or alerts are shown in the app yet: the styles are ready to use."
    ],
    files: [
      [
        "themes/extinction_theme.tres",
        "new"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Captured all four views before and after the change and compared them pixel by pixel: 0 pixels differ in any view.",
      "Navigation still works: simulated clicks switch views and light the right button, as in Step 10.",
      "Built a test-only swatch from the theme: terminal text #4ade80, warning text #f5a524 on #2a2110, critical text #ef4444 on #2a1214, all in Cascadia Mono 15 px.",
      "Listed the theme's contents: 6 panel styles, 5 label styles, the NavBar style and 9 palette colours."
    ],
    verify: [
      "In the open Godot editor, click Reload on the files-changed prompt, then press Play (F5): the app should look exactly as before.",
      "In the FileSystem dock, double-click themes/extinction_theme.tres to open the Theme editor and see every style.",
      "Change a colour there, for example HeaderPanel's panel colour, and press Play: the header changes, showing the app uses the shared theme.",
      "To try the alert styles: add a Label anywhere, set Theme → Type Variation to WarningText or CriticalText, and it turns amber or red."
    ],
    "image": "shots/step11-theme.png",
    "imageCaption": "Test swatch drawn with the shared theme: terminal, warning and critical styles. Not shown in the app."
  },
  {
    n: 12,
    date: "7 Dec 2026",
    title: "Interface resizes correctly with the window",
    changed: [
      "Tested the layout at 11 window sizes plus maximised and fullscreen. The layout already held at every size: no overlaps, nothing off-screen, no clipped text, margins kept.",
      "The one real problem: the window could be dragged down to 64 × 64, and because the interface scales with the window, text became unreadable (8 px at 960 × 540, 3 px at 400 × 300).",
      "Added a minimum window size of 1280 × 720, where 16 px interface text is still about 11 px on screen. If a screen is smaller than that, the minimum shrinks to fit the screen.",
      "The minimum is a setting on the Main node (Min Window Size), handled by a small UI-only script, scripts/ui/window_limits.gd.",
      "Nothing else changed: the scaling, layout, theme and navigation are as before."
    ],
    files: [
      [
        "scripts/ui/window_limits.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Resized a real window to 1920×1080, 1280×720, 2560×1440, 3440×1440, 1920×1200, tall 1080×1350 and wide 2560×600: every panel inside the window, no overlaps, no clipped labels.",
      "Asked for 960×540, 640×360 and 400×300, and asked the operating system directly for 500×300: the window stopped at 1280×720 each time.",
      "Maximised (1920 × 1111 on this screen), fullscreen (1920 × 1200) and back to windowed: the interface filled the window each time, keeping the 24 px margins.",
      "Navigation and the normal start-up run still work, with no errors."
    ],
    verify: [
      "In the open Godot editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Drag the window's corner smaller: it stops at 1280 × 720 and everything stays readable.",
      "Drag it wider, taller, or maximise it: the panels stretch to fill the window, the right panel and button bar keep their size, and the gaps stay even.",
      "To change the limit, select Main in scenes/main.tscn and edit Min Window Size."
    ],
    "image": "shots/step12-1280x720.png",
    "imageCaption": "Real frame at the new minimum window size, 1280 × 720."
  },
  {
    n: 13,
    date: "7 Dec 2026",
    title: "Phase 2: simulation clock starting at Day 1, Hour 00",
    changed: [
      "Added the simulation clock, SimClock, as pure simulation code with no interface parts. It starts when the app starts, at Day 1, Hour 00.",
      "It keeps the current day and hour, can move forward by whole hours (rolling into the next day after Hour 23), report total hours elapsed, and give a readable label such as \"Day 1, Hour 00\".",
      "Start day, start hour and hours per day are settings in config/sim_clock_config.tres, editable in the Inspector.",
      "It is registered as an autoload (Project Settings → Globals), so any later system can read it.",
      "Not done yet, on purpose: the clock does not tick on its own, and nothing on screen shows it. When the app starts it prints \"SimClock started at Day 1, Hour 00\" to Godot's Output panel."
    ],
    files: [
      [
        "scripts/simulation/sim_clock.gd",
        "new"
      ],
      [
        "scripts/simulation/sim_clock_config.gd",
        "new"
      ],
      [
        "config/sim_clock_config.tres",
        "new"
      ],
      [
        "project.godot",
        "edited"
      ]
    ],
    tests: [
      "Both new scripts checked for errors: none.",
      "15 automated clock checks all passed: starts at Day 1, Hour 00; +1 hour gives Hour 01; Hour 23 + 1 rolls to Day 2, Hour 00; +49 hours from Day 2, Hour 00 gives Day 4, Hour 01; 0 or negative hours are ignored; reset returns to the start.",
      "Changing the settings in memory to start Day 3, Hour 07 with 10-hour days gave Day 3, Hour 07, then Day 4, Hour 02 after 5 hours. The settings file was left unchanged.",
      "The real app starts with the clock at Day 1, Hour 00 and the interface and navigation behave as before."
    ],
    verify: [
      "The new autoload is in project.godot, so in the open editor use Project → Reload Current Project.",
      "Project → Project Settings → Globals → Autoload: SimClock should be listed.",
      "Press Play (F5) and open the Output panel at the bottom of the editor: it shows \"SimClock started at Day 1, Hour 00\".",
      "Open config/sim_clock_config.tres to see or change the start day, start hour and hours per day."
    ],
    note: "The screen looks the same as Step 12: the clock is not displayed yet."
  },
  {
    n: 14,
    date: "7 Dec 2026",
    title: "One simulation hour per real second",
    changed: [
      "The simulation clock now runs by itself: one simulation hour passes every real second, so a simulated day takes 24 seconds.",
      "Leftover fractions of a second carry over between frames, so no time is lost or gained. If a frame takes longer than a second, the clock catches up by the right number of hours.",
      "The speed is a setting, Real Seconds Per Hour (1.0), in config/sim_clock_config.tres.",
      "Added a Print Each Hour setting (on), so every new hour shows in Godot's Output panel while nothing on screen displays the clock. Turn it off in the same file.",
      "The clock follows Godot's game time, so it advances while the app is running and the game isn't paused. There's no pause or speed control yet.",
      "Still simulation-only code: no interface changes."
    ],
    files: [
      [
        "scripts/simulation/sim_clock.gd",
        "edited"
      ],
      [
        "scripts/simulation/sim_clock_config.gd",
        "edited"
      ],
      [
        "config/sim_clock_config.tres",
        "edited"
      ]
    ],
    tests: [
      "12 automated timing checks passed: half a second adds nothing, a full second adds one hour, 60 frames at 60 fps add one hour, 3.7 s adds 3 hours and keeps 0.7 s for later, 18 s crosses into Day 2, zero or negative time is ignored, and at 2 s per hour it takes 2 s to add an hour.",
      "Real wall-clock run in a real window: 6.00 seconds passed and exactly 6 simulation hours passed (Day 1, Hour 06).",
      "Recorded the real app for exactly 5 seconds at a fixed 60 fps: the Output showed Hour 01 through Hour 05, one per second.",
      "The Step 13 clock tests and navigation still pass."
    ],
    verify: [
      "In the open editor, click Reload if asked about changed files, then press Play (F5).",
      "Open the Output panel: after \"SimClock started at Day 1, Hour 00\" a new line appears every second, Day 1, Hour 01, Hour 02, and so on.",
      "Leave it running for 24 seconds: it rolls over from Day 1, Hour 23 to Day 2, Hour 00.",
      "To try another speed, open config/sim_clock_config.tres, set Real Seconds Per Hour to 0.5 or 2, and press Play again."
    ],
    note: "The screen still looks the same as Step 12: the clock runs but isn't displayed yet."
  },
  {
    n: 15,
    date: "7 Dec 2026",
    title: "Simulation day and hour shown in the header",
    changed: [
      "Added a ClockLabel at the right end of the header, 16 px from the edge, showing the clock as \"Day 1, Hour 00\".",
      "It uses a new HeaderClock style in the shared theme: light grey (#c9ced8) monospaced text, so the line doesn't jiggle as the digits change.",
      "The clock now announces each change with a time_changed signal. The label listens and redraws only when the hour changes, instead of checking every frame.",
      "The display is a small UI-only script, scripts/ui/clock_display.gd, that reads the clock and never changes it. The clock still has no interface code."
    ],
    files: [
      [
        "scripts/ui/clock_display.gd",
        "new"
      ],
      [
        "scripts/simulation/sim_clock.gd",
        "edited"
      ],
      [
        "themes/extinction_theme.tres",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Both changed scripts checked for errors: none.",
      "Real window: the label started at Day 1, Hour 00, changed 4 times in 4.2 seconds, and always matched the clock.",
      "Pushed the clock forward directly: the label showed Day 2, Hour 00 at the day rollover and Day 100, Hour 07 with a three-digit day.",
      "At 1600×900, 1280×720 and 2400×900 windows: the label stayed inside the header, 16 px from the right, well clear of the title.",
      "Recorded the app for exactly 5 seconds: the last frame reads Day 1, Hour 05. Earlier clock tests and navigation still pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "The right end of the header shows Day 1, Hour 00, ticking up one hour per second.",
      "After 24 seconds it rolls over to Day 2, Hour 00.",
      "Resize the window: the time stays pinned to the top-right corner."
    ]
  },
  {
    n: 16,
    date: "7 Dec 2026",
    title: "Pause button that freezes the clock",
    changed: [
      "Added a Pause button in the header, just left of the clock. Click it to freeze the simulation clock; it then reads Resume and stays lit green. Click again to carry on.",
      "The clock now has a paused state. While paused it ignores the passing of time entirely, and any part-hour already built up is kept, so resuming picks up exactly where it stopped.",
      "The clock announces pause and resume, and the button follows it, so pausing from elsewhere in code also updates the button.",
      "Only the clock freezes: the rest of the interface, such as the navigation buttons, keeps working.",
      "The button's two labels are settings on the button (Pause Text, Resume Text) and it uses a new, slightly smaller HeaderButton style. The clock's box was narrowed to its text so the two sit side by side."
    ],
    files: [
      [
        "scripts/ui/pause_button.gd",
        "new"
      ],
      [
        "scripts/simulation/sim_clock.gd",
        "edited"
      ],
      [
        "themes/extinction_theme.tres",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Both changed scripts checked for errors: none.",
      "Logic: a paused clock ignored 5 seconds of time; 0.6 s built up before pausing plus 0.4 s after resuming made exactly one hour.",
      "Real window with simulated mouse clicks: one click paused the clock, the button switched to Resume and stayed lit, and 3.2 real seconds later the clock and header hadn't moved.",
      "A second click resumed it: the button said Pause again and 2.6 seconds later the clock had gained 2 hours.",
      "At 1600×900, 1280×720 and 2400×900: the button stays in the header, clear of the title, at least 8 px from the clock text, with Resume fitting.",
      "All earlier clock tests, navigation and a 5-second recording still pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Watch the header clock count up, then click Pause: the clock stops and the button turns green and reads Resume.",
      "Wait a few seconds, then click Resume: the clock carries on from where it stopped.",
      "While paused, click the World / AI Lab / Systems / Intel buttons: they still switch screens."
    ]
  },
  {
    n: "16a",
    date: "7 Dec 2026",
    title: "Pause button looks like a media player's",
    changed: [
      "The pause button now shows symbols instead of words: two vertical bars (pause) while the clock runs, and a sideways triangle (play) while it's paused.",
      "The symbols are drawn in code in the theme's button colours: grey normally, green on hover, and green with a lit border while paused. No image files were added.",
      "The button is now a small square, 34 × 26 px, in the same spot just left of the clock.",
      "Hovering over it shows a tooltip, Pause or Resume. Those words are still settings on the button, and the symbol height (12 px) is a new Icon Size setting.",
      "The clock's pause behaviour from Step 16 is unchanged."
    ],
    files: [
      [
        "scripts/ui/pause_button.gd",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Checked the changed script for errors: none.",
      "Measured the drawn symbol pixel by pixel. Running: two separate bars, each the same width on every row, 12 px tall, centred in the button. Paused: one triangle with a flat left edge, 1 px wide at the tips and 10 px in the middle, pointing right, in green.",
      "Hovering over the button turns the pause bars green.",
      "Simulated clicks still pause and resume the clock: frozen for 2.5 s while paused, ticking again after resume.",
      "At 1600×900, 1280×720 and 2400×900 the button stays in the header, clear of the title and the clock.",
      "The Step 13–15 clock tests, navigation and a 5-second recording still pass. My first pixel check wrongly counted the button's green border as part of the symbol; I narrowed it to the inside of the button and it passed."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Left of the header clock is a small button showing two vertical bars.",
      "Click it: the clock stops and the button shows a green play triangle. Click again: the clock carries on and the bars come back.",
      "Hover over the button to see it turn green and show a Pause or Resume tooltip."
    ]
  },
  {
    n: 17,
    date: "7 Dec 2026",
    title: "1×, 2× and 4× speed buttons",
    changed: [
      "Added three speed buttons, 1×, 2× and 4×, in the header just left of the pause button. The current speed's button stays lit green. The app starts at 1×.",
      "At 1× one simulation hour passes per real second, at 2× two hours, and at 4× four hours (a simulated day in 6 seconds).",
      "The clock now has a speed setting. Part-hours carry over when you change speed, and the speed is kept while paused.",
      "The list of speeds and the starting speed are settings in config/sim_clock_config.tres (Speed Options, Start Speed). The buttons are built from that list, so adding, say, 8× is a settings change only.",
      "The buttons are a UI-only script (scripts/ui/speed_buttons.gd) that asks the clock to change speed and follows the clock's current speed."
    ],
    files: [
      [
        "scripts/ui/speed_buttons.gd",
        "new"
      ],
      [
        "scripts/simulation/sim_clock.gd",
        "edited"
      ],
      [
        "scripts/simulation/sim_clock_config.gd",
        "edited"
      ],
      [
        "config/sim_clock_config.tres",
        "edited"
      ],
      [
        "themes/extinction_theme.tres",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "All changed scripts checked for errors: none.",
      "Clock logic: at 2× one second makes 2 hours, at 4× one second makes 4 hours and half a second makes 2; a part-hour built up at 4× carries over to 1×; zero or negative speeds are ignored; a paused clock stays frozen at 4× and keeps its speed.",
      "Real window, real seconds, simulated clicks: 3 hours in 3.00 s at 1×, 6 hours at 2×, 12 hours at 4×. Exactly one button lit each time; clicking the lit one again keeps it.",
      "Pause still freezes the clock at 4× and the 4× button stays lit; setting the speed from code lights the matching button.",
      "At 1600×900, 1280×720 and 2400×900 the row stays in the header, 8 px from the pause button, clear of the title, with every label fitting.",
      "All earlier tests (Steps 13–16a), navigation and a 5-second recording at 1× still pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "The header shows 1× 2× 4×, then the pause button, then the clock. 1× is lit.",
      "Click 2×: the clock counts two hours per second. Click 4×: four hours per second, a new day every 6 seconds.",
      "Pause while at 4×, then resume: it carries on at 4×. Click 1× to return to normal speed.",
      "To change the speeds offered, edit Speed Options in config/sim_clock_config.tres."
    ]
  },
  {
    n: 18,
    date: "7 Dec 2026",
    title: "Central simulation tick, once per simulated hour",
    changed: [
      "Added sim_tick to the simulation clock: the central heartbeat future simulation systems will connect to for their hourly work.",
      "It fires exactly once for every simulated hour, in order, carrying the new day, hour and total hours since Day 1, Hour 00.",
      "If several hours pass in one frame (at 4× speed, a slow frame, or a direct jump), the clock now steps through them one at a time, so no hour is skipped and none fires twice.",
      "It never fires while paused or when the clock is reset.",
      "The existing time_changed signal (used by the header clock) is unchanged: it still fires once per change, however many hours passed.",
      "The Output panel line now says \"SimClock tick: Day 1, Hour 01\", one per tick. Nothing on screen changed."
    ],
    files: [
      [
        "scripts/simulation/sim_clock.gd",
        "edited"
      ]
    ],
    tests: [
      "Checked the clock script for errors: none.",
      "Half an hour gives no tick; a full hour gives exactly one ([Day 1, Hour 01, total 1]).",
      "A 10-hour jump in a single frame gives 10 ticks, and a 49-hour jump gives 49, all consecutive with no gaps or repeats, crossing two midnights on Hour 00 of Days 2 and 3. time_changed fired once for that jump.",
      "At 4× one second gives 4 ticks; paused and reset give none.",
      "Real time with the running clock: 4 ticks in 4.00 s at 1×, 16 ticks in 4.00 s at 4×, always matching the hours the clock moved and in order.",
      "All earlier tests (Steps 13–17), navigation and a 5-second recording (5 tick lines) still pass."
    ],
    verify: [
      "In the open editor, click Reload if asked about changed files, then press Play (F5).",
      "In the Output panel a line \"SimClock tick: Day 1, Hour 01\" appears each simulated hour; at 4× they arrive four per second.",
      "Pause: the tick lines stop. Resume: they continue from the next hour with none missing.",
      "In scripts/simulation/sim_clock.gd, the sim_tick signal is at the top with a note on how systems should use it."
    ],
    note: "The screen looks the same as Step 17: this step only adds the tick signal for later systems."
  },
  {
    n: 19,
    date: "7 Dec 2026",
    title: "Daily simulation tick, once per simulated day",
    changed: [
      "Added a second signal to the simulation clock, sim_day_tick, which fires exactly once each time a new simulated day begins. It carries the number of the day that just started.",
      "It fires at the rollover to Hour 00, right after that hour's sim_tick, so daily work always happens after the hourly work for the same moment.",
      "Like the hourly tick, it never skips or repeats a day when several pass at once, and it doesn't fire for the starting day, while paused, or on reset.",
      "It follows the Hours Per Day setting, so with 10-hour days it fires every 10 hours.",
      "The Output panel now also prints \"SimClock new day: Day 2\" at each rollover. Nothing on screen changed."
    ],
    files: [
      [
        "scripts/simulation/sim_clock.gd",
        "edited"
      ]
    ],
    tests: [
      "Checked the clock script for errors: none.",
      "23 hours give no day tick; the 24th gives exactly one, for Day 2, straight after the Day 2, Hour 00 hourly tick.",
      "A 5-day jump in one call gives 5 day ticks (Days 3–7) in order, each right after its Hour 00 tick, alongside 120 hourly ticks.",
      "At 4× six seconds give one day tick; paused and reset give none; with 10-hour days, 25 hours give ticks for Days 2 and 3.",
      "Real time at 4× for 13 seconds: exactly two day ticks, for Day 2 and Day 3, each at Hour 00.",
      "All earlier tests (Steps 13–18) and navigation still pass. A 25-second recording at 1× printed \"SimClock new day: Day 2\" right after Day 2, Hour 00."
    ],
    verify: [
      "In the open editor, click Reload if asked about changed files, then press Play (F5).",
      "Wait 24 seconds at 1× (or 6 at 4×): the Output panel shows \"SimClock tick: Day 2, Hour 00\" followed by \"SimClock new day: Day 2\".",
      "Each further day adds one more \"new day\" line, never two.",
      "In scripts/simulation/sim_clock.gd, sim_day_tick sits under sim_tick at the top, with a note on how to use it."
    ]
  },
  {
    n: 20,
    date: "7 Dec 2026",
    title: "Debug display of total simulation ticks",
    changed: [
      "Added a debug line in the middle of the header: \"DEBUG  ticks since start: 0\", counting every simulation tick since the app started.",
      "The count lives in the simulation clock (ticks_since_start), which adds one each time it sends sim_tick. Resetting the clock's time doesn't clear it, since it counts from when the game started.",
      "The display is a UI-only script that reads that count and refreshes on each tick. It's small grey monospaced text, using a new DebugLabel style in the shared theme, so it doesn't compete with the real interface.",
      "To hide it, untick Visible on Header → TickDebugDisplay. Its wording is a setting (Text Format) on the same node."
    ],
    files: [
      [
        "scripts/ui/tick_debug_display.gd",
        "new"
      ],
      [
        "scripts/simulation/sim_clock.gd",
        "edited"
      ],
      [
        "themes/extinction_theme.tres",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Both changed scripts checked for errors: none.",
      "Clock logic: the count starts at 0; after 3 ticks, a 49-hour jump and 4 ticks at 4× it reads 56, exactly the number of ticks sent; pausing adds nothing; resetting the time keeps the count.",
      "Real window: the display started at 0 and read 3 after 3 seconds at 1×, matching both the clock's count and the ticks received; about 8 more in 2 seconds at 4×; frozen while paused; +30 after a 30-hour jump.",
      "At 1600×900, 1280×720 and 2400×900 the text stays centred in the header, well clear of the title and the speed buttons.",
      "All earlier tests (Steps 13–19), navigation and a 5-second recording still pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "The middle of the header shows DEBUG  ticks since start: 0, going up by one each simulated hour.",
      "At 4× it climbs four per second; paused, it stops.",
      "It always equals the hours shown by the clock: for example Day 2, Hour 17 is 41 ticks."
    ]
  },
  {
    n: "C2",
    date: "7 Dec 2026",
    title: "Pause stops every tick; 4× gives the same results as 1×",
    changed: [
      "Audited the clock against the two checkpoint rules and found two gaps, both now fixed.",
      "Gap 1: at 4×, several hours can pass in one frame. If simulation code paused the game during one of those hours, the rest of that frame's hours still ticked, so 4× could end up ahead of 1×. Now the clock checks for a pause before every hour; unfinished hours are held back and tick after resume, exactly as at 1×.",
      "Gap 2: jumping the clock forward directly (advance_hours) ignored pause. It now does nothing while paused.",
      "Wrote the frame-rate rules into the clock's own documentation for all future simulation code: game calculations happen only in the hourly and daily tick signals, in whole simulated hours, never using frame time. Frame rate and speed only change when ticks arrive, never what they do.",
      "Nothing on screen changed."
    ],
    files: [
      [
        "scripts/simulation/sim_clock.gd",
        "edited"
      ]
    ],
    tests: [
      "Determinism proof: a test-only model of game calculations (a checksum, a compounding decimal value and a daily counter) driven only by ticks, which pauses the game at hour 37 and stops at hour 240.",
      "Ran it at 1×, 2× and 4×; at 3, 30, 60 and 144 fps; with irregular frame times; and with speed switching mid-run. All 10 runs gave identical results to the last decimal place: checksum 1076753708, value 20357.096443996354, 10 days, Day 11, Hour 00. No tick ever arrived while paused.",
      "The same proof against the clock as it was before this checkpoint failed: at 4× with slow frames it ticked once after the model paused, ending at hour 241 with a different checksum. So the fix was needed.",
      "Real engine, real SimClock, engine-enforced fixed frame rates: 1× and 4× at 30 and 144 fps all stopped at Day 3, Hour 00 after 48 ticks with checksum 776012706 and value 1702.940003752268, using anywhere from 361 to 6,912 frames.",
      "While paused, a 50-hour jump and 100 seconds of time both did nothing. A pause at hour 5 inside an 8-hour batch ticked only 5; the other 3 ticked right after resume.",
      "All earlier tests (Steps 13–20), navigation and a 5-second recording still pass."
    ],
    verify: [
      "In the open editor, click Reload if asked about changed files, then press Play (F5).",
      "Click pause: the clock, the debug tick count and the Output panel's tick lines all stop.",
      "Run at 4× until, say, Day 3, then compare: the debug tick count always equals the hours on the clock, exactly as at 1×.",
      "Read the rules at the top of scripts/simulation/sim_clock.gd. Every later simulation system will follow them."
    ],
    note: "The determinism tests live in my scratch folder for now; they can be added to the project as permanent tests if you'd like."
  },
  {
    n: 21,
    date: "7 Dec 2026",
    title: "Phase 3: flat vector world map on the World screen",
    changed: [
      "The World screen now shows a flat world map: dark green land with bright green coastlines on a dark ocean, with a faint grid every 30° of longitude and latitude.",
      "The coastlines are simplified outlines I drew by hand as longitude/latitude points (595 points, 28 landmasses including the main islands, plus the Caspian and Black Seas as inland water). No map files were downloaded.",
      "The outlines are data, not code: data/world/world_map.json. A small data-only loader reads it (scripts/world/world_map_data.gd), and a separate display script draws it (scripts/ui/world_map_view.gd).",
      "Flat (equirectangular) projection from 180°W to 180°E and 58°S to 84°N, so Antarctica is left off. The map keeps its proportions and stays centred as the window changes size.",
      "Colours and coastline width are WorldMap entries in the shared theme. The shown area and grid spacing are settings on the WorldMap node.",
      "The map replaces the World screen's dim placeholder label. The other three screens are unchanged. The map is static: nothing on it changes over time yet."
    ],
    files: [
      [
        "data/world/world_map.json",
        "new"
      ],
      [
        "scripts/world/world_map_data.gd",
        "new"
      ],
      [
        "scripts/ui/world_map_view.gd",
        "new"
      ],
      [
        "themes/extinction_theme.tres",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Both new scripts checked for errors: none.",
      "Data: loads 28 landmasses and 2 lakes; every outline is clean (no edge crosses another, so each fills correctly) and every point is a valid longitude/latitude. A missing file is reported without crashing.",
      "Layout at 1920×1080, 1280×720, 2400×900 and 1080×1350: the map keeps its 360:142 shape, fits inside the screen, fills its width or height, and stays centred.",
      "Read the drawn colour at 11 known places: Central Africa, Australia, the Amazon, Siberia and Canada are land; the mid-Atlantic, Pacific, Indian Ocean, Caspian Sea, Mediterranean and Hudson Bay are water.",
      "Navigation: the map shows on World and hides on AI Lab, Systems and Intel, which keep their labels.",
      "All earlier tests, the Checkpoint 2 determinism proof and a 5-second recording still pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "The app opens on World, showing the world map in the central display.",
      "Resize or maximise the window: the map scales with it and keeps its shape.",
      "Switch to AI Lab and back: the map hides and reappears.",
      "Open data/world/world_map.json to see or edit the outlines, and themes/extinction_theme.tres (WorldMap) to change the colours."
    ],
    note: "Superseded in Step 22: the hand-drawn outlines were replaced by accurate country borders."
  },
  {
    n: 22,
    date: "7 Dec 2026",
    title: "Every country has a unique ID and is a selectable map region",
    changed: [
      "With your approval, downloaded Natural Earth's public-domain 1:110m country borders (819 KB) and converted them into the project's own file, data/world/countries.json (175 KB). It replaces Step 21's hand-drawn continent outlines, which had no borders.",
      "176 countries, each with a unique identifier: its three-letter Natural Earth code (FRA, JPN, BRA...). Also stored: name, two-letter ISO code and continent. Antarctica is left out as it isn't a country.",
      "Every country is now its own region on the map. Hover over one to highlight it and see a tooltip like \"France (FRA)\". Click to select it: it fills brighter green with a bright outline. Click the sea to clear the selection.",
      "The map data (scripts/world/world_map_data.gd) can find which country is at any longitude/latitude, independent of the screen, so later simulation code can use it. Enclaves work: a point in Lesotho returns Lesotho, not South Africa.",
      "The map announces selection changes (country_selected) for later features. Nothing else uses the selection yet.",
      "Hover and selection are drawn on a separate layer, so the full map isn't redrawn on every mouse move. Highlight colours are new WorldMap entries in the shared theme.",
      "Borders follow Natural Earth's de facto lines, so disputed areas such as Northern Cyprus, Somaliland and Kosovo are separate regions."
    ],
    files: [
      [
        "data/world/countries.json",
        "new"
      ],
      [
        "data/world/world_map.json",
        "removed"
      ],
      [
        "scripts/world/world_map_data.gd",
        "rewritten"
      ],
      [
        "scripts/ui/world_map_view.gd",
        "rewritten"
      ],
      [
        "themes/extinction_theme.tres",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Data: 176 countries, all 176 IDs unique three-letter codes, every country named, every border shape fillable.",
      "Lookups at 20 known places all correct: Paris → FRA, Tokyo → JPN, Taipei → TWN, a point in Lesotho → LSO while nearby South Africa → ZAF, the Gulf of Guinea, mid-Pacific and Caspian → sea. (My first US test point, New York City, fell just offshore at this map's simplified detail, so I used an inland one.)",
      "For every one of the 176 countries, a point inside it returns that country, and a real simulated mouse click there selects exactly that country, with one selection event each.",
      "Clicking the sea clears the selection; hovering France shows \"France (FRA)\"; no tooltip over sea; unknown IDs are ignored.",
      "Selected Brazil is drawn bright green while neighbouring Argentina stays plain land colour.",
      "Nine countries are under 4 px across on a 1920×1080 screen (Cyprus, Northern Cyprus, Gambia, Jamaica, Luxembourg, Puerto Rico, Palestine, Qatar, Trinidad and Tobago). They're selectable, but fiddly to click until the map can zoom.",
      "Found and fixed a bug before it reached you: two lines in the display script needed an explicit type or Godot wouldn't load the map.",
      "All earlier tests, the Checkpoint 2 determinism proof, navigation and a 5-second recording still pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Move the mouse over the map: each country lights up as you pass over it; pause for a moment to see its name and ID.",
      "Click a country: it stays highlighted with a bright outline. Click another to move the selection; click the sea to clear it.",
      "Open data/world/countries.json to see every country's id, name and code."
    ],
    note: "Step 22a groups these countries into 59 selectable regions; the individual countries and their IDs are kept underneath."
  },
  {
    n: "22a",
    date: "7 Dec 2026",
    title: "Map simplified to 59 gameplay regions",
    changed: [
      "Grouped the 176 countries into 59 regions for gameplay. Large or distinct countries keep their own region (United States, China, Russia, Japan, Brazil, Egypt and others); neighbouring smaller countries are combined by geography, such as Central America, Benelux, the Balkans, West Africa and Central Asia.",
      "The grouping is its own editable file, data/world/regions.json: each region has a unique ID (USA, CENTAM, NORDIC...), a name and its member countries. Change it to rebalance the map; no code changes needed. A country left out becomes its own region automatically.",
      "Each region's member borders are merged into one outline when the map loads (26 ms), so borders between countries in the same region disappear and only region borders are drawn.",
      "Regions are now the selectable map areas: hover to highlight, click to select, click the sea to clear. The tooltip shows the region's name and ID, plus its member countries, e.g. \"Central America (CENTAM)\" followed by Belize, Guatemala, ...",
      "The 176 countries and their IDs are kept underneath, so later systems can still work per country. The map data can say which region and which country are at any point.",
      "Kept separate on purpose: Taiwan, and North and South Korea, as distinct regions. Grouping choices like Levant & Cyprus or the Southern Cone with the Falklands are geographic, not political."
    ],
    files: [
      [
        "data/world/regions.json",
        "new"
      ],
      [
        "scripts/world/world_map_data.gd",
        "edited"
      ],
      [
        "scripts/ui/world_map_view.gd",
        "rewritten"
      ]
    ],
    tests: [
      "Both changed scripts checked for errors: none.",
      "Grouping: 59 regions (within 50–60), all IDs unique, and every one of the 176 countries in exactly one region.",
      "Merging: 13 land-joined groups (Visegrad, Central Europe, Caucasus, Central Asia, Sahel, East Africa, Sudan, Horn of Africa and more) each became a single outline. Zambezi has two, correctly, because Angola's Cabinda exclave is separate land. My first test wrongly expected one, and also wrongly expected France to merge with the distant French Southern Lands; I fixed those expectations, not the map.",
      "Lookups: Berlin and Vienna are both Central Europe, Warsaw is Visegrad, Lesotho is Southern Africa, Taipei is Taiwan, open sea is no region.",
      "Clicking inside every one of the 176 countries selected the right region, and all 59 regions were reached this way. The sea clears the selection; unknown IDs are ignored.",
      "Read the drawn pixels on shared borders: Germany–Austria, Poland–Czechia, Kenya–Tanzania and Argentina–Uruguay (same region) are no longer drawn; Germany–France, USA–Canada and China–India (different regions) still are.",
      "All earlier tests, the Checkpoint 2 determinism proof, navigation and a 5-second recording still pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "The map has far fewer borders: Africa is 13 regions, Europe a handful of blocks.",
      "Hover over Central America: the whole isthmus lights up together; pause to see the region name and its seven countries.",
      "Click a region to select it, click the sea to clear.",
      "Open data/world/regions.json to see or change which countries make up each region."
    ]
  },
  {
    n: 23,
    date: "7 Dec 2026",
    title: "Countries change colour on mouse hover (already built; verified)",
    changed: [
      "No code changes: hover colouring was built in Step 22 as part of making each map area selectable, and carried over to regions in Step 22a.",
      "Moving the mouse over a region tints the whole region green (land #1b2e24 becomes #234e35) and lights its border; moving off, onto the sea or out of the map restores it straight away.",
      "Hover is drawn on its own layer, so it responds instantly without redrawing the whole map. A selected region keeps its stronger selected colour while hovered.",
      "The tint is the WorldMap → hover colour in the shared theme (green at 18% strength), so it can be made stronger or a different colour without code."
    ],
    files: [],
    tests: [
      "With the mouse away, all 59 regions show plain land colour.",
      "Hovered each of the 59 regions in turn with simulated mouse movement: each one turned exactly the hover colour, and a region elsewhere on the map stayed unchanged every time.",
      "Hovering Central America tinted Guatemala and Panama together: the whole region changes, not just one country.",
      "Moving onto the sea and leaving the map both removed the tint; hovering the selected region (Brazil) kept the selected colour."
    ],
    verify: [
      "Press Play (F5) and move the mouse slowly across the map: each region lights up green as the pointer enters it and returns to normal as it leaves.",
      "To change the hover colour, open themes/extinction_theme.tres and edit WorldMap → Colors → hover."
    ],
    "image": "shots/step23-hover.png",
    "imageCaption": "Real frame: Central America hovered, tinted green as one region."
  },
  {
    n: 24,
    date: "7 Dec 2026",
    title: "Clicking a country selects it and outlines its borders (already built; verified)",
    changed: [
      "No code changes: click-to-select with a border outline was built in Step 22 and carried over to regions in Step 22a.",
      "Clicking a region selects it: it fills brighter green and its whole border is traced with a bright 2 px outline (#9effc2), including detached parts such as Alaska and Hawaii for the United States.",
      "The outline follows the region's outer border only: lines between countries inside the same region are not outlined.",
      "Clicking another region moves the selection and its outline; clicking the selected region again keeps it; clicking the sea clears it.",
      "Outline colour and thickness are WorldMap → selected_border and selected_border_width in the shared theme."
    ],
    files: [],
    tests: [
      "Before any click, no region is outlined.",
      "Clicked each of the 59 regions in turn: each was selected and 100% of its border samples showed the bright outline, while a distant region never did.",
      "With Central Europe selected, its outer border is outlined but the Germany–Austria line inside it is not.",
      "Clicking the selected region again kept it selected; clicking the sea cleared both the selection and the outline.",
      "My first version of this test sampled single pixels at segment midpoints and counted borders shared with the newly selected neighbour as leftovers, so it under-reported. Screenshots showed the outlines were correct; I fixed the test (3×3 pixel sampling, distant-region check), not the game."
    ],
    verify: [
      "Press Play (F5) and click a region: it lights up with a bright outline all the way round.",
      "Click the United States: Alaska and Hawaii are outlined too.",
      "Click Central Europe: the outline goes round Germany, Austria and Switzerland together, with no line between them.",
      "Click another region to move the outline; click the sea to clear it."
    ],
    "image": "shots/step24-select.png",
    "imageCaption": "Real frame: the United States selected, outlined including Alaska and Hawaii."
  },
  {
    n: 25,
    date: "7 Dec 2026",
    title: "Selected country's name in the information panel",
    changed: [
      "The right-hand information panel now shows the selected region's name at the top, in bold 22 px light text (#e6e9ef), 16 px in from the edges.",
      "With nothing selected it shows \"No country selected\" in dim grey. Clicking the sea returns to that message.",
      "Long names wrap onto a second line if needed; all 59 current names fit on one line.",
      "It's a display-only script (scripts/ui/selected_region_label.gd) that listens to the map's selection signal; the map and data are unchanged.",
      "The empty-state wording and the two text styles are settings: Empty Text on the label, and new InfoTitle and InfoEmpty styles in the shared theme."
    ],
    files: [
      [
        "scripts/ui/selected_region_label.gd",
        "new"
      ],
      [
        "themes/extinction_theme.tres",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Checked the new script for errors: none.",
      "Starts with \"No country selected\" in the dim style.",
      "Clicked each of the 59 regions: the panel showed exactly that region's name every time, in the bold style, and every name stayed inside the panel.",
      "Clicking the sea brought back the empty message; selecting from code (Southern Africa) updated the panel too.",
      "At 1280×720 and 2400×900 the name stays at the panel's top-left with 16 px margins.",
      "All earlier tests, including the region, hover and selection tests from Steps 22a–24, the Checkpoint 2 determinism proof, navigation and a 5-second recording, still pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "The information panel on the right says \"No country selected\".",
      "Click a region on the map: its name appears at the top of the panel. Click another to change it.",
      "Click the sea: the panel goes back to \"No country selected\"."
    ]
  },
  {
    n: 26,
    date: "7 Dec 2026",
    title: "Mouse-wheel zoom on the map",
    changed: [
      "Scrolling the mouse wheel over the map zooms in and out, 1.2× per notch, from the whole map (1×) up to 8×. Touchpad scrolling zooms smoothly in smaller steps.",
      "Zoom heads toward the mouse pointer: the place under the cursor stays under the cursor, so you aim with the mouse and scroll.",
      "The zoomed map always fills its frame: near an edge it stops rather than showing empty space past the edge of the world.",
      "The map is now drawn inside a clipping area the size of the map frame, so a zoomed map never spills outside it.",
      "Hover, tooltips, click-to-select and the selection outline all work at any zoom; the zoom is kept when the window is resized.",
      "Zoom limits and step are settings on the WorldMap node (Min Zoom 1, Max Zoom 8, Zoom Step 1.2). There's no drag-to-pan yet: to move around, zoom out and back in elsewhere."
    ],
    files: [
      [
        "scripts/ui/world_map_view.gd",
        "edited"
      ]
    ],
    tests: [
      "Checked the script for errors: none.",
      "Starts at 1× showing the whole map. One wheel notch gives exactly 1.2×; six give 1.2⁶ = 2.986×, with one zoom event per notch.",
      "Zooming six notches toward Paris kept Paris on exactly the same screen pixel (765.87, 165.43) and France still under the cursor.",
      "Clicking Belgium while zoomed selected Benelux. Hover tooltip over Tokyo while zoomed read \"Japan (JPN)\".",
      "30 more notches stopped at 8×; 40 notches out stopped at 1× and returned exactly to the whole map.",
      "Zooming at the top-left and bottom-right corners, and at 8×, the map always covered the whole frame with no gaps. Scrolling outside the map didn't zoom.",
      "Resizing to 1280×720, 2400×900 and back kept the zoom level and full coverage.",
      "All earlier tests (region, hover, selection and info-panel tests, Checkpoint 2 determinism proof, clock tests), navigation and a 5-second recording still pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Point at Europe and scroll up: the map zooms in toward the pointer. Keep scrolling: it stops at 8×.",
      "Scroll down to zoom back out to the whole world.",
      "While zoomed, hover and click small regions such as Benelux or the Caribbean: they're much easier to hit.",
      "To change the limits, select WorldMap in scenes/main.tscn and edit the Zoom settings."
    ]
  },
  {
    n: 27,
    date: "7 Dec 2026",
    title: "Click-and-drag map panning",
    changed: [
      "Hold the left mouse button and drag to move the zoomed map; it follows the mouse exactly. The cursor changes to a drag hand while dragging.",
      "A click still selects: a press only becomes a drag once the mouse moves more than 4 px, and releasing after a drag doesn't change the selection. Selection now happens on release rather than press.",
      "The map stops at the edges of the world, so you can't drag it off-screen. At 1× the whole world already fits, so there's nothing to drag.",
      "Panning doesn't redraw the map: it's drawn once per zoom level on its own layer, and dragging just slides that layer inside the clipping frame.",
      "Hover highlight and tooltip pause while dragging and come back on release. If the window loses focus mid-drag, the drag ends cleanly.",
      "The drag threshold is a setting on the WorldMap node (Panning → Drag Threshold, 4 px)."
    ],
    files: [
      [
        "scripts/ui/world_map_view.gd",
        "edited"
      ]
    ],
    tests: [
      "Checked the script for errors: none.",
      "At 1×, a 300 px drag didn't move the map and didn't select anything.",
      "At 4×, a (200, 80) px drag moved Paris by exactly (200, 80) on screen, with zero map redraws during the pan; releasing over the Sahel didn't select it.",
      "After panning, a click with a 2 px wobble still selected Japan; a following 30 px drag showed the drag cursor, cleared hover, and left Japan selected.",
      "Dragging 5,000 px right/down stopped with the world's top-left corner (Alaska) in the corner of the frame; dragging the other way stopped at the bottom-right. The map always covered its frame.",
      "Zooming after panning still anchors on the pointer; resizing to 1280×720, 2400×900 and back kept the 6× zoom and full coverage.",
      "Checked a screenshot after panning to South Asia: I thought Bangladesh looked left out of the highlight, so I checked: Dhaka, Kathmandu, Thimphu, Delhi and Colombo are all inside the region, and a zoomed crop shows Bangladesh highlighted. The dip was the Bay of Bengal coast.",
      "All earlier tests, including Step 26's zoom test, the Checkpoint 2 determinism proof, navigation and a 5-second recording, still pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Scroll to zoom in, then hold the left button and drag: the map follows the mouse and the cursor becomes a hand.",
      "Drag towards an edge of the world: the map stops there.",
      "Click (without dragging) a region: it still selects. Drag and release over a region: the selection doesn't change."
    ]
  },
  {
    n: 28,
    date: "7 Dec 2026",
    title: "Reset view button for map position and zoom",
    changed: [
      "Added a \"Reset view\" button in the top-right corner of the World screen, over the map, 20 px in from the edges. Hovering shows \"Reset map position and zoom\".",
      "Clicking it returns the map to the starting view in one step: whole world, 1× zoom, no panning.",
      "It's greyed out while the map is already at the starting view, and lights up as soon as you zoom or pan.",
      "The selected region stays selected after a reset.",
      "Clicking the button never clicks the map underneath it. It only appears on the World screen.",
      "The map gained reset_view() and is_default_view() for this; the button is a small UI-only script (scripts/ui/reset_view_button.gd)."
    ],
    files: [
      [
        "scripts/ui/reset_view_button.gd",
        "new"
      ],
      [
        "scripts/ui/world_map_view.gd",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Both changed scripts checked for errors: none.",
      "Disabled at start; enabled after zooming to 5× and panning; one click returned zoom to 1× and the view exactly to its starting position, and disabled the button again.",
      "France stayed selected through the reset. Zooming back out to 1× by other means also disabled the button.",
      "Clicked the button while Iran was underneath it on the zoomed map: nothing on the map was selected. Pressing it while disabled changed nothing.",
      "At 1920×1080, 1280×720 and 2400×900 it stays 20 px from the top-right corner with its label fitting; it's hidden on the AI Lab screen.",
      "All earlier tests, including Steps 26–27 zoom and pan tests, the Checkpoint 2 determinism proof, navigation and a 5-second recording, still pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "The \"Reset view\" button in the map's top-right corner starts greyed out.",
      "Zoom in and drag the map somewhere: the button lights up.",
      "Click it: the whole world is back, and the button greys out again."
    ]
  },
  {
    n: 29,
    date: "7 Dec 2026",
    title: "Country data file: name, region, identifier and continent",
    changed: [
      "Created data/world/country_info.json with one entry for each of the 59 map countries (as you chose, the selectable gameplay countries rather than the 176 real ones underneath).",
      "Each entry has an identifier (USA, BENELUX, CENTAM...), a display name, a geographic region and a continent. Example: Benelux, Western Europe, Europe.",
      "21 geographic regions such as Northern America, Western Europe, Middle East, East Asia, Southeast Asia and West Africa; 6 continents: Africa 13, Asia 20, Europe 12, North America 6, Oceania 3, South America 5.",
      "This file is now the one place map country names live. regions.json keeps only each map country's identifier and its member real countries, so names can't drift apart between two files.",
      "The map data loads the file and attaches name, region and continent to each map country, ready for later systems. It reports any map country missing from the file, unknown identifiers and duplicates; if the file is missing, the game still runs using identifiers as names.",
      "Nothing on screen changed: names shown on the map and in the information panel are exactly as before."
    ],
    files: [
      [
        "data/world/country_info.json",
        "new"
      ],
      [
        "data/world/regions.json",
        "edited"
      ],
      [
        "scripts/world/world_map_data.gd",
        "edited"
      ],
      [
        "scripts/ui/world_map_view.gd",
        "edited"
      ]
    ],
    tests: [
      "Both changed scripts checked for errors: none.",
      "The file parses; it has 59 entries, every one with a non-empty identifier, name, region and continent; identifiers are unique; continents are only the six expected names.",
      "Its identifiers are exactly the map's 59 country identifiers.",
      "Compared every displayed name with a copy of the grouping file saved before the change: all 59 identical.",
      "Spot checks: Benelux → Western Europe, Europe; Central America → Central America, North America; Japan → East Asia, Asia; Zambezi → Southern Africa, Africa; Russia → Eastern Europe, Europe.",
      "Each map country's continent matches the continent Natural Earth gives its member countries.",
      "With the info file missing, the map still loads all 59 map countries, using identifiers as names.",
      "The normal app start shows no data warnings. All earlier tests, the Checkpoint 2 determinism proof, navigation and a 5-second recording still pass."
    ],
    verify: [
      "Open data/world/country_info.json to see every map country's identifier, name, region and continent.",
      "Change a name there (for example \"Benelux\" to \"Low Countries\"), reload the project and press Play: hovering or selecting that area shows the new name.",
      "In the open editor, click Reload on the files-changed prompt first; the map and info panel otherwise look and behave exactly as before."
    ],
    note: "The screen looks the same as Step 28: this step adds data for later systems."
  },
  {
    n: 30,
    date: "7 Dec 2026",
    title: "Search field to select a country by name",
    changed: [
      "Added a \"Search country…\" field in the top-left corner of the World screen, over the map (opposite Reset view).",
      "As you type, up to 8 suggestions appear underneath. It searches map country names and identifiers, and also the real countries inside them: typing \"germany\" suggests \"Central Europe — Germany\". Upper/lower case doesn't matter.",
      "Best matches come first: exact name, then names starting with the text, then a word starting with it, then names containing it.",
      "Click a suggestion, or use Up/Down then Enter, to select that country: it's highlighted on the map and its name appears in the information panel. Enter on its own picks the best match. Escape clears the field.",
      "Clicks on the field or the suggestions never reach the map underneath.",
      "Matching lives in the map data (search()), so other systems can reuse it; the field is a UI-only script. The shared theme gained matching styles for text fields and lists (dark panel, green focus border and highlight).",
      "Not added: the map doesn't move to the chosen country. If you're zoomed in elsewhere, the selection is made but may be off-screen; Reset view shows it."
    ],
    files: [
      [
        "scripts/ui/map_search.gd",
        "new"
      ],
      [
        "scripts/world/world_map_data.gd",
        "edited"
      ],
      [
        "themes/extinction_theme.tres",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Both new and changed scripts checked for errors: none.",
      "Search logic: \"japan\" and \"JAPAN\" find Japan; \"germany\" finds Central Europe via Germany; \"kenya\" finds East Africa; \"benelux\" and \"CENTAM\" work as identifiers; \"korea\" finds both Koreas; \"south\" puts South Asia, South Korea, Southern Africa and Southern Cone first; at most 8 results; nonsense finds nothing.",
      "Searching each of the 59 map country names returns that country first, and each of the 176 real country names finds the map country it belongs to.",
      "In the running app with real key presses: typing \"germ\" suggested \"Central Europe — Germany\"; Enter selected it and the info panel showed Central Europe; Down, Down, Enter on \"south\" selected the second suggestion; clicking the Japan suggestion selected Japan; Escape cleared the field; Enter with no matches changed nothing.",
      "With the map zoomed so Canada sat directly under the search box, clicking the Japan suggestion selected Japan (not Canada), and clicking the field selected nothing.",
      "At 1920×1080, 1280×720 and 2400×900 the field stays 20 px from the top-left, 280 px wide, clear of Reset view; hidden on other screens.",
      "Found and fixed before testing: the \"…\" in the placeholder was written in the wrong text encoding by a shell command and came out garbled; re-saved as UTF-8.",
      "All earlier tests, the Checkpoint 2 determinism proof, navigation and a 5-second recording still pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Click \"Search country…\" in the map's top-left corner and type \"germ\": Central Europe — Germany is suggested. Press Enter: Central Europe is selected and named in the info panel.",
      "Type \"south\", press Down twice and Enter: the second suggestion is selected.",
      "Type something and press Escape to clear it."
    ]
  },
  {
    n: "C3",
    date: "7 Dec 2026",
    title: "Explore the whole planet, click countries, show names; no gameplay running",
    changed: [
      "No code changes: this checkpoint verifies Phase 3 as a whole.",
      "Recorded your rule for what comes next: real geography is used for presentation only; all upcoming gameplay attributes will be fictional and procedurally assigned, never modelled on real-world infrastructure vulnerabilities. Saved to memory so it applies to every later step.",
      "Confirmed nothing gameplay-related exists yet. The only running system is the simulation clock; the only things listening to it are two displays (header clock and debug tick count). The data files hold only borders, groupings, names, regions and continents."
    ],
    files: [],
    tests: [
      "End-to-end tour with real mouse input at the 8× maximum zoom: all four corners of the world (far north-west, north-east, south-west, south-east) were reached by dragging.",
      "Each of the 59 map countries was dragged into view, clicked, selected, and named correctly in the information panel.",
      "Reset view brought back the whole planet afterwards.",
      "Only one autoload (SimClock) is running; no other systems."
    ],
    verify: [
      "Press Play (F5): zoom in with the wheel, drag around the whole world, click countries and read their names in the panel; use Search or Reset view at any time."
    ]
  },
  {
    n: 31,
    date: "7 Dec 2026",
    title: "Phase 4: CountryState data structure with all 14 attributes",
    changed: [
      "Added CountryState (scripts/simulation/country_state.gd): the simulation record for one map country, holding its identifier and the fourteen gameplay attributes from your Phase 4 table, in the same order.",
      "Each attribute is a decimal number from 0 to 100. Anything outside that range is clamped when set (−12 becomes 0, 150 becomes 100, an invalid number becomes 0), so values can never escape the scale.",
      "Attributes can be read and written directly (state.security) or by name, nudged up or down with change_value(), copied, compared exactly, and saved to / loaded from a dictionary or JSON without losing precision.",
      "All values start at 0. No country has a CountryState yet and nothing is generated: filling them from fictional archetypes is for later steps. Nothing uses real-world data.",
      "Pure simulation code: no interface, nothing on screen changed."
    ],
    files: [
      [
        "scripts/simulation/country_state.gd",
        "new"
      ]
    ],
    tests: [
      "Checked the script for errors: none.",
      "Exactly fourteen attributes, with names and order matching the Phase 4 table; each starts at 0.",
      "Setting and reading by property and by name; clamping of −12, 150 and an invalid number; change_value adding, capping at 100 and going back down; unknown attribute names rejected without changing anything.",
      "Saving to a dictionary and to JSON text and loading back gives an exactly equal state; a copy is independent of the original; partial or junk data loads safely.",
      "Applying the same 1,000 changes to two states gives identical results, all within 0–100.",
      "Checkpoint 2 determinism proof, Step 29–30 data and search tests, the Checkpoint 3 tour and a 5-second app run still pass."
    ],
    verify: [
      "Open scripts/simulation/country_state.gd to see the fourteen attributes, each with its gameplay purpose in the notes at the top.",
      "In the editor, CountryState now appears as a type you can use in scripts. Nothing changes on screen yet."
    ],
    note: "The screen looks the same as Step 30: this step adds the data structure the rest of Phase 4 builds on."
  },
  {
    n: 32,
    date: "7 Dec 2026",
    title: "Each country has its own independent CountryState",
    changed: [
      "Added WorldState (scripts/simulation/world_state.gd), registered as a global that starts with the app. It creates one separate CountryState for each of the 59 map countries.",
      "The country list comes from data/world/regions.json, the same file that defines the map, so every selectable country gets exactly one state and the two can't get out of step.",
      "States are created in the file's order (United States first, Madagascar last), so the world is built identically every time.",
      "Other code can ask WorldState for one country's state by id, for all states in order, or for the id list; an unknown id simply returns nothing. reset() rebuilds a fresh set.",
      "All values are still 0 and nothing reads or changes them yet: WorldState holds data and runs nothing. Filling the values from fictional archetypes comes later.",
      "On start the Output panel now also says \"WorldState: created 59 country states\". Nothing on screen changed."
    ],
    files: [
      [
        "scripts/simulation/world_state.gd",
        "new"
      ],
      [
        "project.godot",
        "edited"
      ]
    ],
    tests: [
      "Checked the script for errors: none.",
      "WorldState starts with the app and holds 59 states, for exactly the same 59 identifiers as the map and as country_info.json.",
      "Each state carries its own country's identifier; all 59 are separate objects; all start at 0; an unknown id returns nothing.",
      "Independence: setting Japan's security to 80 and AI influence to 12.5 left the other 58 untouched; giving all 59 different values, each kept its own.",
      "The order is identical on every load; reset() gives fresh states at 0.",
      "Earlier tests still pass: CountryState, clock, Checkpoint 2 determinism, country info, and the Checkpoint 3 tour. I updated the tour's \"only SimClock is running\" check, which this step intentionally changes: it now confirms both globals exist and that only the debug display listens to the simulation ticks.",
      "The app starts normally, printing the WorldState line after the clock's."
    ],
    verify: [
      "WorldState is registered in project.godot, so in the open editor use Project → Reload Current Project.",
      "Project → Project Settings → Globals → Autoload: SimClock and WorldState are listed.",
      "Press Play (F5): the Output panel shows \"WorldState: created 59 country states\"."
    ],
    note: "The screen looks the same as Step 30: the 59 states exist but don't hold values yet."
  },
  {
    n: 33,
    date: "7 Dec 2026",
    title: "Fictional starting attributes from a deterministic random seed",
    changed: [
      "Every country's 14 attributes are now filled in when the game starts, with fictional values drawn at random from editable ranges, using a fixed seed (20261207). The same seed always gives exactly the same world; a different seed gives a different, equally repeatable one.",
      "Each country's numbers come only from the seed and its identifier: nothing uses real-world data. Each country has its own random stream, so its values don't depend on which other countries exist or in what order they're generated.",
      "Starting ranges are settings in config/country_generation_config.tres, e.g. Security 20–85, Infrastructure health 35–90, Population weight 5–100, Adaptation 10–30. AI influence and Alert level start at 0 everywhere.",
      "Fairness, so no country starts objectively easier to influence: purely random numbers left New Zealand and Southern Africa weaker than another country on all 10 defensive attributes. Now each country's random values are balanced so its resistance total (the 10 defensive attributes plus Digitalization counted in reverse) is exactly the same everywhere, 560.0. Countries still differ in where their strengths and weaknesses are.",
      "Population weight isn't part of the balance (it isn't about resistance). Balancing can be turned off, and the attribute lists changed, in the same config file.",
      "No archetypes yet: this step is seeded random generation only. Nothing on screen changed; the Output panel's WorldState line now shows the seed and a checksum of the whole world (2236409288)."
    ],
    files: [
      [
        "scripts/simulation/country_generator.gd",
        "new"
      ],
      [
        "scripts/simulation/country_generation_config.gd",
        "new"
      ],
      [
        "config/country_generation_config.tres",
        "new"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited"
      ]
    ],
    tests: [
      "All new and changed scripts checked for errors: none.",
      "Started the game twice as completely separate processes: all 826 values (59 countries × 14) were identical, checksum 2236409288 both times. Resetting with the same seed in-process gives the identical world; seed 12345 gives a different world that is itself repeatable.",
      "All 826 values are inside their configured ranges, at one decimal place; AI influence and Alert level are 0 everywhere.",
      "Japan generated on its own matches Japan in the full world, and generating all 59 in reverse order gives the same values.",
      "Fairness: every country's resistance total is exactly 560.0, and no country is below another on every resistance attribute. Before balancing, two countries were.",
      "Variety survives balancing: every balanced attribute still has 40+ different values across countries, with a spread of at least 20% of its range (e.g. Security runs 20.0–85.0).",
      "Changing a range in the config changes the result.",
      "Updated Step 32's two \"all values start at 0\" checks, which this step intentionally changes. All earlier tests, the Checkpoint 2 determinism proof and the Checkpoint 3 tour still pass."
    ],
    verify: [
      "In the open editor, click Reload if asked about changed files, then press Play (F5).",
      "The Output panel shows \"WorldState: created 59 country states (seed 20261207, checksum 2236409288)\". Run it again: the checksum is the same.",
      "Change World Seed in config/country_generation_config.tres and run again: a different checksum, the same every time with that seed.",
      "The numbers aren't shown on screen yet."
    ],
    note: "The screen looks the same as Step 30: the values exist in the simulation but aren't displayed yet."
  },
  {
    n: 34,
    date: "7 Dec 2026",
    title: "Selected country's attributes in the information panel",
    changed: [
      "Selecting a country now lists its fourteen attributes in the information panel, below its name, in the order of your Phase 4 table.",
      "Each row shows the attribute's name, its value to one decimal place, and a thin green bar showing where it sits on the 0–100 scale. Hovering a row shows what the attribute does (e.g. Security: \"Resistance to player influence\").",
      "With nothing selected, the list is hidden and the panel just says \"No country selected\".",
      "Display only: it reads the country's values from the simulation and never changes them. It refreshes when the selection changes and on every simulation tick, so it will stay current once values start changing in later steps.",
      "Row text and bar colours are new AttributeName, AttributeValue and AttributeBar styles in the shared theme."
    ],
    files: [
      [
        "scripts/ui/country_attributes_panel.gd",
        "new"
      ],
      [
        "themes/extinction_theme.tres",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Checked the new script for errors: none.",
      "Hidden with nothing selected; fourteen rows in the table's order.",
      "Selected each of the 59 countries: all 14 numbers and bars matched that country's simulation values exactly, every time (826 values).",
      "The display doesn't change values; when the test changed Japan's Security in the simulation to 99, the panel showed 99.0 after the next tick.",
      "Clearing the selection hides the list; row tooltips show each attribute's purpose.",
      "At 1920×1080, 1280×720 and 2400×900 all fourteen rows fit inside the panel below the name (last row ends at 658 px of 992).",
      "All earlier tests pass. The Checkpoint 3 check that only one display listens to the ticks no longer fit, since this panel also listens; it now checks the real point instead: every tick listener is a display script, and 100 simulated hours leave all 826 values unchanged."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Click any country: its name and fourteen attribute rows appear on the right.",
      "Click another country: the values change to that country's. Click the sea: the list disappears.",
      "Hover over a row to see what that attribute does."
    ]
  },
  {
    n: 35,
    date: "7 Dec 2026",
    title: "Debug button: selected country's infrastructure health −10",
    changed: [
      "Added an amber \"DEBUG  Infrastructure health −10\" button at the bottom of the information panel. Each click lowers the selected country's Infrastructure health by 10 points.",
      "Values never go below 0: the last click stops at exactly 0, and the button then greys out for that country. It's also greyed out while nothing is selected.",
      "The change goes through a new single entry point in the simulation, WorldState.change_attribute(country, attribute, amount), which keeps values within 0–100 and announces each change. Later systems will use the same entry point.",
      "The information panel updates straight away when a change is announced, even while the clock is paused, instead of waiting for the next tick.",
      "Debug changes only last until the world is reset or the game restarts: the next start regenerates the same seeded world.",
      "The button's attribute and amount are settings on the button node, so it can be repurposed for other debug checks. Its look is a new DebugButton style (amber on dark) so it stands apart from the real interface."
    ],
    files: [
      [
        "scripts/ui/debug_attribute_button.gd",
        "new"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited"
      ],
      [
        "scripts/ui/country_attributes_panel.gd",
        "edited"
      ],
      [
        "themes/extinction_theme.tres",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "All new and changed scripts checked for errors: none.",
      "Greyed out with nothing selected; enabled after selecting Brazil.",
      "With the clock paused, one real click took Brazil's Infrastructure health from 84.4 to 74.4, and the panel showed 74.4 immediately; the clock didn't move.",
      "Nothing else changed: Brazil's other 13 attributes and all 58 other countries were identical before and after.",
      "Eight more clicks reached exactly 0, the panel showed 0.0, and the button greyed out.",
      "Selecting Japan re-enabled it; a click changed Japan only, leaving Brazil at 0, and didn't change the map selection.",
      "change_attribute announces each change and rejects unknown countries or attributes; reset restores the seeded world (checksum 2236409288) and the panel follows.",
      "At 1920×1080, 1280×720 and 2400×900 the button sits at the bottom of the panel, below all fourteen rows, with its label fitting.",
      "All earlier tests, including Checkpoints 2 and 3, still pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Click a country, then click \"DEBUG  Infrastructure health −10\" at the bottom of the panel: its Infrastructure health drops by 10 and the bar shortens.",
      "Keep clicking: it stops at 0 and the button greys out. Pause the clock first if you like; it works the same.",
      "Select another country: the button works again for that one. Restart the game: the original values return."
    ]
  },
  {
    n: 36,
    date: "7 Dec 2026",
    title: "Changing one country never changes another",
    changed: [
      "Audited every way code could reach country data. Each country already had its own CountryState object holding plain numbers, and copies, saved dictionaries and the list of states were already independent.",
      "Found and fixed one real leak: WorldState.get_country_ids() handed out its own internal list of countries, so code that edited the list it got back would have silently rewritten WorldState's list, which could make countries vanish from lookups. It now hands out a copy.",
      "Added a permanent test inside the project, tests/country_isolation_test.gd, so this can be re-checked any time. For every country and every attribute it changes that one value four different ways and checks that all other 825 values stay exactly the same; it also pushes three countries to 0 and 100 on everything, checks handed-out lists are copies, and presses the debug button for all 59 countries through the real interface.",
      "Run it from the project folder; it exits with code 0 when everything passes, so it can be automated later. The tests/ and docs/ folders are now excluded from the Windows export, so neither ships with the game.",
      "Nothing on screen changed."
    ],
    files: [
      [
        "tests/country_isolation_test.gd",
        "new"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited"
      ],
      [
        "export_presets.cfg",
        "edited"
      ]
    ],
    tests: [
      "Before the fix, a probe showed that editing the list from get_country_ids() changed WorldState's own list; after the fix it doesn't.",
      "The new permanent test: 3,304 single-value changes (826 values × 4 ways) each altered only their own value and took effect; the world was restored exactly afterwards.",
      "United States, Central Asia and Madagascar each pushed to 0 and to 100 on all fourteen attributes: no other country affected.",
      "Editing the lists WorldState hands out leaves the world untouched; all 59 countries have their own object.",
      "The debug button, pressed once for each of the 59 countries in the real interface, changed only that country's Infrastructure health each time.",
      "19 checks, all passed, in 4.6 seconds, exit code 0. All earlier tests, including Checkpoints 2 and 3 and Steps 31–35, still pass."
    ],
    verify: [
      "Run the isolation test from the project folder:",
      "Godot_v4.7.2-stable_win64_console.exe --path . --quit-after 20000 --script res://tests/country_isolation_test.gd",
      "It prints each check and ends with \"RESULT: all passed (19 checks)\".",
      "In the game: select a country, use the debug button, then select a different country; its values are unchanged."
    ],
    note: "The screen looks the same as Step 35."
  },
  {
    n: 37,
    date: "7 Dec 2026",
    title: "Global stability: weighted average of all countries' stability",
    changed: [
      "Added global stability, calculated as every country's Social stability averaged with each country weighted by its Population weight (the attribute whose purpose is \"contribution to global statistics\"): sum(stability × weight) ÷ sum(weight).",
      "So heavily weighted countries count for more: −10 stability in the heaviest country (Turkey, weight 99.8) moves global stability about 15× more than in the lightest (Russia, weight 6.5). These weights are the fictional generated ones, not real populations.",
      "It's calculated fresh from the current values whenever asked (WorldState.get_global_stability()), so it's always up to date, and WorldState announces global_stability_changed whenever it actually changes.",
      "Edge cases: if every weight were 0 it falls back to a plain average; with no countries it's 0.",
      "Which attribute is averaged and which is the weight are settings in config/global_stats_config.tres. The maths is its own small simulation module (scripts/simulation/global_stats.gd) so other global statistics can reuse it.",
      "Not displayed on screen yet: the Output panel shows \"WorldState: global stability 56.80\" at startup."
    ],
    files: [
      [
        "scripts/simulation/global_stats.gd",
        "new"
      ],
      [
        "scripts/simulation/global_stats_config.gd",
        "new"
      ],
      [
        "config/global_stats_config.tres",
        "new"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited"
      ]
    ],
    tests: [
      "All new and changed scripts checked for errors: none.",
      "Matches an independent hand calculation: 56.7972 (the plain, unweighted average would be 57.3525). The same value, 56.7971645126, in two separate processes.",
      "Worked examples: (80×30 + 20×10) ÷ 40 = 65; all weights 0 → plain average 50; a weight-0 country doesn't count; no countries → 0; all countries at 42 → exactly 42.",
      "Live changes through WorldState.change_attribute: −10 stability in Turkey moved global by −0.301, exactly −10 × weight ÷ total weight; in Russia by −0.020. Undoing returns exactly to the start; each change is announced; changing Infrastructure health doesn't affect it.",
      "Raising Canada's population weight from 49.2 to 79.2 moved global stability from 56.7972 to 57.0504, exactly as calculated. My first version of this check used Russia, whose stability (57.3) is almost exactly the global average, so its weight barely matters; I switched to the country furthest from the average.",
      "Reset restores the starting value; the order countries are listed in makes no difference. The permanent isolation test and all earlier tests still pass."
    ],
    verify: [
      "Press Play (F5): the Output panel shows \"WorldState: global stability 56.80\".",
      "Change Stability Attribute or Weight Attribute in config/global_stats_config.tres and run again to see a different figure.",
      "It isn't shown on screen yet."
    ],
    note: "The screen looks the same as Step 35: global stability is calculated but not yet displayed."
  },
  {
    n: 38,
    date: "7 Dec 2026",
    title: "Global stability shown in the header",
    changed: [
      "The header now shows \"Global stability  56.8\" on its right side, just left of the speed buttons, in the same light monospaced style as the clock. Hovering it explains what it is.",
      "Display only: it reads the simulation's global stability and never changes it.",
      "It updates the moment a country's stability or population weight changes through the simulation (even while paused), when the world is reset, and on every simulation tick.",
      "Wording and number format are settings on the label (Text Format, Value Format)."
    ],
    files: [
      [
        "scripts/ui/global_stability_display.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "Checked the new script for errors: none.",
      "Shows exactly the simulation's value: \"Global stability  56.8\" at start.",
      "With the clock paused, Turkey's stability −30 changed it to 55.9 immediately; an unrelated Infrastructure change left it alone; a change made without announcing appeared on the next tick (55.6); reset brought back 56.8.",
      "At 1920×1080, 1280×720 and 2400×900 it stays inside the header, well clear of the centre debug text and at least 8 px left of the speed buttons.",
      "The permanent isolation test and all earlier tests, including Checkpoints 2 and 3 and the Step 37 global stability test, still pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "The header reads \"Global stability  56.8\" to the left of the 1× 2× 4× buttons.",
      "The debug button only changes infrastructure, so the number won't move yet in normal play; it will once later steps change stability."
    ],
    "image": "shots/step38-header.png",
    "imageCaption": "The header: title, debug tick count, Global stability 56.8, speed and pause buttons, clock."
  },
  {
    n: 39,
    date: "7 Dec 2026",
    title: "Map coloured by country stability, green at 100 to dark red at 0",
    changed: [
      "Each country on the map is now filled according to its Social stability: green (#218c42) at 100, amber (#8c731a) at 50, dark red (#5c0d0d) at 0, blending smoothly in between.",
      "Right now stabilities run from 30 to 85 (the generation range), so the map shows greens, olives and ambers; the deepest reds will appear as stability falls in later steps.",
      "Colours update the moment a country's stability changes through the simulation (even while paused), on reset, and on each tick. The map only redraws when a colour actually changes, so ordinary ticks cost nothing.",
      "Hover and selection still show on top; borders, zoom and panning are unchanged.",
      "The colour scale, the attribute it follows, and an on/off switch are in config/map_coloring_config.tres; switched off, countries return to the plain land colour.",
      "Display only: the map reads stability from WorldState and never changes it."
    ],
    files: [
      [
        "scripts/ui/world_map_view.gd",
        "edited"
      ],
      [
        "scripts/ui/map_coloring_config.gd",
        "new"
      ],
      [
        "config/map_coloring_config.tres",
        "new"
      ]
    ],
    tests: [
      "Both new and changed scripts checked for errors: none.",
      "Scale: 0 is a dark red, 100 is green, and higher stability is steadily greener and less red.",
      "All 59 countries' on-screen pixels match the colour their stability calls for.",
      "Australia set to 100, 50 and 0 through the simulation: pixels exactly green, amber and dark red; each change redrew the map once.",
      "An unrelated change (infrastructure) and five quiet ticks caused no redraw; a silent change appeared on the next tick; reset restored the colours.",
      "The selected country still stands out; with colouring switched off, countries are plain land colour.",
      "Updated the Step 22a borders test and Step 23 hover test, which compared pixels against the old single land colour: they now compare against each country's own colour, and pass (internal borders hidden, real borders drawn, hover tint on every region). All other earlier tests and the permanent isolation test pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "The map is now coloured: greener countries are more stable, amber ones less so.",
      "Click a country and compare its Social stability in the panel with its colour.",
      "To try the extremes, set a Stability range in config/country_generation_config.tres to, e.g., 0–20 and run again: those countries turn dark red."
    ]
  },
  {
    n: 40,
    date: "7 Dec 2026",
    title: "Map overlay selector: Stability, Security, AI influence, Alert level",
    changed: [
      "Added a row of four buttons at the bottom-left of the World map: Stability, Security, AI influence and Alert level. The lit button shows which overlay the map is coloured by; Stability is lit at the start.",
      "Each overlay has its own colour scale: Stability dark red → amber → green (as in Step 39); Security dark navy → bright blue; AI influence dark grey → bright magenta; Alert level dark grey → orange → bright yellow. Hovering a button explains its scale.",
      "Every country starts at 0 AI influence and 0 alert level, so those two overlays show the whole map in the same dark grey for now; countries will light up once something raises those values.",
      "Switching overlays recolours the map at once and doesn't touch selection, hover, zoom or panning. Live updates work for every overlay, as in Step 39.",
      "The overlays, their order, names, attributes, colour scales and descriptions, plus which one shows at start, are all editable in config/map_coloring_config.tres. Adding a fifth overlay there adds a fifth button.",
      "Display only: the overlays read WorldState and never change it."
    ],
    files: [
      [
        "scripts/ui/map_overlay.gd",
        "new"
      ],
      [
        "scripts/ui/map_overlay_selector.gd",
        "new"
      ],
      [
        "scripts/ui/map_coloring_config.gd",
        "rewritten"
      ],
      [
        "config/map_coloring_config.tres",
        "rewritten"
      ],
      [
        "scripts/ui/world_map_view.gd",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "All new and changed scripts checked for errors: none.",
      "Four buttons in order; clicking each lights only that button and recolours all 59 countries by its attribute (on-screen pixels checked); clicking a button never selects a country.",
      "Security's scale runs from #1a1f33 to #409ee6, clearly different from Stability's colours.",
      "AI influence: all 59 countries share the 0 colour; giving Brazil 80 AI influence through the simulation turned it magenta (#a127b7) immediately while others stayed grey; back on Stability, Brazil shows its stability colour.",
      "Switching overlay from code lights the matching button; an out-of-range overlay is ignored.",
      "At 1920×1080, 1280×720 and 2400×900 the row sits 20 px in from the map's bottom-left, clear of search and Reset view, with every label fitting.",
      "Full regression: all earlier tests and the permanent isolation test pass. The Step 24 selection test missed one click once in a windowed run, then passed three reruns in a row; nothing sits over that spot, so it was a stray input event, not a bug."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "At the bottom-left of the map, click Security: the map turns shades of blue. Click a bright country and check its Security in the panel is high.",
      "Click AI influence and Alert level: the whole map goes dark grey, because every country starts at 0.",
      "Click Stability to return to the Step 39 colours. Hover each button to read its scale."
    ]
  },
  {
    n: "C4",
    date: "7 Dec 2026",
    title: "A world of independently adjustable country states; global stability follows them",
    changed: [
      "No code changes: this checkpoint verifies Phase 4 as a whole.",
      "Each of the 59 map countries has its own 14-attribute state; changing one never touches another, and global stability recalculates the moment any country's social stability changes.",
      "Worth knowing: the only in-game control so far is the debug button, which lowers infrastructure health. Global stability is built from social stability, so pressing that button changes the country's panel but not the header number. Seeing the header move from inside the game needs a control that changes social stability, which no step has asked for yet."
    ],
    files: [],
    tests: [
      "All 826 attributes (59 countries × 14) adjusted one at a time: each change applied exactly, no other country moved, everything reverted cleanly.",
      "Setting the heaviest country's stability (Turkey, fictional weight 99.8) to 0 dropped global stability 56.80 → 55.70, matching the weighted formula, and the header updated at once, even while paused.",
      "The lightest country (Russia, weight 6.5) moved it only 0.11: the weighting works. Changes to other attributes leave global stability alone.",
      "Selected Japan, changed its stability: the info panel and its map colour updated immediately. Debug button: Japan's infrastructure −10, other 58 countries untouched.",
      "100 simulated hours change nothing (no gameplay systems run yet); reset restores the seeded world (checksum 2236409288) and 56.8 in the header."
    ],
    verify: [
      "Press Play (F5), click a country, press the debug button: only that country's Infrastructure health drops, by 10 each press.",
      "To see global stability move, lower a Stability range in config/country_generation_config.tres and run again: the header number and the map colours change."
    ]
  },
  {
    n: 41,
    date: "7 Dec 2026",
    title: "Phase 5: persistent PlayerState for the stolen AI",
    changed: [
      "Added PlayerState (scripts/simulation/player_state.gd): the simulation record of the player's stolen AI, holding the five primary resources from your Phase 5 table: Data, Compute, Energy, AI Integrity and Exposure.",
      "Limits: nothing can go below 0. Data, Compute and Energy have no upper limit; AI Integrity and Exposure are percentages and stop at 100. Out-of-range or invalid values are clamped.",
      "Resources can be read and written directly or by name, nudged with change_value(), copied, compared, and turned into a dictionary or JSON and back without losing precision, ready for saving when a later step asks for it.",
      "Persistent: a new global, Player, creates one PlayerState when the game starts and keeps it until the game quits. Switching screens or rebuilding the interface never replaces it.",
      "Starting values match your table (Data 100, Compute 100, Energy 100, AI Integrity 100%, Exposure 0%) and are editable in config/player_config.tres.",
      "Nothing uses the resources yet: no display, no income or costs, and ticks don't touch them. The Output panel now also says \"Player: created PlayerState …\" at start."
    ],
    files: [
      [
        "scripts/simulation/player_state.gd",
        "new"
      ],
      [
        "scripts/simulation/player.gd",
        "new"
      ],
      [
        "scripts/simulation/player_config.gd",
        "new"
      ],
      [
        "config/player_config.tres",
        "new"
      ],
      [
        "project.godot",
        "edited (Player global)"
      ]
    ],
    tests: [
      "All three new scripts checked for errors: none.",
      "Five resources in order with their names; limits hold (−5 → 0, 250000.5 stays, 140% → 100%, NaN → 0).",
      "Copies are independent; a JSON round trip is exact; unknown keys are ignored.",
      "Player global starts with the table's values. After changing Data, switching through all four screens and rebuilding the whole interface, it is still the same object with the same value.",
      "200 simulated hours change nothing; reset gives fresh starting values; the world's checksum is unaffected.",
      "Full regression passes. Updated two tests, not the game: the Checkpoint 3 test now expects the new Player global, and the Step 24 selection test retries a click that a real mouse movement over its window can swallow (it had failed about 1 run in 4, each time on a different country)."
    ],
    verify: [
      "Godot asks to reload because project settings changed: use Project → Reload Current Project.",
      "Project → Project Settings → Globals shows Player alongside SimClock and WorldState.",
      "Press Play (F5): the Output panel shows \"Player: created PlayerState\" with Data 100, Compute 100, Energy 100, AI Integrity 100, Exposure 0. Nothing on screen changes yet.",
      "Open config/player_config.tres to edit the starting values."
    ],
    note: "The screen looks the same as Step 40: this step adds the data structure the rest of Phase 5 builds on."
  },
  {
    n: 42,
    date: "7 Dec 2026",
    title: "Data, Compute, Energy, AI Integrity and Exposure variables in PlayerState",
    changed: [
      "No code changes: these five variables were already added in Step 41, which went further than that step asked. They are data, compute, energy, ai_integrity and exposure in scripts/simulation/player_state.gd.",
      "From now on, a step that asks only for a structure gets an empty structure; fields wait for the step that names them."
    ],
    files: [],
    tests: [
      "Step 41's tests already cover all five: names and order, limits (no negatives; AI Integrity and Exposure stop at 100%), copying and JSON round trip, and the Player global's starting values."
    ],
    verify: [
      "Open scripts/simulation/player_state.gd: the five variables are near the top, each with its limit.",
      "Press Play (F5): the Output panel lists all five in the \"Player: created PlayerState\" line."
    ],
    note: "The screen looks the same as Step 40."
  },
  {
    n: 43,
    date: "7 Dec 2026",
    title: "Initial values: Data 100, Compute 100, Energy 100, AI Integrity 100, Exposure 0",
    changed: [
      "The Player global already started at these values (Step 41 read them from config/player_config.tres), but a PlayerState created on its own still started at all zeros.",
      "Now every new PlayerState starts at Data 100, Compute 100, Energy 100, AI Integrity 100% and Exposure 0%, wherever it's created.",
      "The values live in one place, config/player_config.tres, and are editable there. The same numbers are built into player_config.gd as a fallback if that file is ever missing.",
      "Player.reset() now simply makes a new PlayerState. Loading a saved dictionary that lacks a resource gives it its initial value instead of 0."
    ],
    files: [
      [
        "scripts/simulation/player_state.gd",
        "edited"
      ],
      [
        "scripts/simulation/player.gd",
        "edited"
      ],
      [
        "scripts/simulation/player_config.gd",
        "edited (comment only)"
      ]
    ],
    tests: [
      "A new PlayerState, the Player global and the config file all give 100, 100, 100, 100, 0; so does the built-in fallback.",
      "Editing the config to Data 250 / Exposure 12 changed what new states and Player.reset() start with; restoring it restored them.",
      "Spending the current state doesn't change what a new state starts with.",
      "Step 41's test updated for the new starting point (a bare PlayerState was 0s, now the initial values); full regression passes."
    ],
    verify: [
      "Open config/player_config.tres in the Inspector: Start Data 100, Start Compute 100, Start Energy 100, Start AI Integrity 100, Start Exposure 0.",
      "Press Play (F5): the Output panel's \"Player: created PlayerState\" line shows those values. Change one in the config, run again, and the line follows."
    ],
    note: "The screen looks the same as Step 40."
  },
  {
    n: 44,
    date: "7 Dec 2026",
    title: "Resource bar shows Data, Compute, Energy, AI Integrity and Exposure",
    changed: [
      "The empty resource bar under the header now shows the five resources left to right: Data 100, Compute 100, Energy 100, AI Integrity 100%, Exposure 0%.",
      "Each is a small grey name followed by its value in monospace. Values are green; Exposure is red, as in your table, since it's the one to keep low. The two percentage resources get a %.",
      "Values are rounded down, so the bar never shows more than you have (37.9 Data shows as 37).",
      "Hovering a resource shows what it's for (the descriptions from your table).",
      "The bar reads the Player global every frame, so any change shows on the next frame, even while paused. It only reads: it never changes a resource, and the frame rate can't affect gameplay.",
      "Which resources use red, the gap and the tooltips are settings on the Resources node; the text styles are ResourceName, ResourceValue and ResourceValueWarning in the theme."
    ],
    files: [
      [
        "scripts/ui/resource_bar_display.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ],
      [
        "themes/extinction_theme.tres",
        "edited"
      ]
    ],
    tests: [
      "New script checked for errors: none.",
      "Five resources in order with their starting values; four green, Exposure red.",
      "Inside the resource bar, vertically centred, 24 px from the left, with clear gaps; all five fit at 1280×720, 1920×1080 and 2400×900.",
      "Changed all five while paused (37.9, 40, 1,234,567, 72.5%, 9.99%): the bar showed 37, 40, 1234567, 72%, 9% on the next frame; reset showed the starting values again.",
      "50 simulated hours and 30 frames of display left the resources unchanged.",
      "The Step 10 screen-switch check added the scene before the globals finished starting and hit an error: the bar now waits quietly until Player is ready. Full regression passes."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Under the header: Data 100, Compute 100, Energy 100, AI Integrity 100%, Exposure 0% (red).",
      "Hover each one to read its description. Nothing changes them yet, so the numbers stay put."
    ]
  },
  {
    n: 45,
    date: "7 Dec 2026",
    title: "One Data point every simulated hour",
    changed: [
      "The Player global now listens to the hourly simulation tick and adds 1 Data each simulated hour: 101 after Hour 01, 124 after a full day.",
      "It runs only on the simulation tick, never on frames or real time: pausing stops it, and 1×, 2× and 4× give exactly the same Data for the same number of hours (4× just gets there sooner).",
      "Only Data changes. Compute, Energy, AI Integrity, Exposure and every country are untouched.",
      "The amount is editable as Data Per Hour (under Income) in config/player_config.tres.",
      "The resource bar already re-reads values every frame, so Data visibly counts up with the clock."
    ],
    files: [
      [
        "scripts/simulation/player.gd",
        "edited"
      ],
      [
        "scripts/simulation/player_config.gd",
        "edited"
      ],
      [
        "config/player_config.tres",
        "edited"
      ]
    ],
    tests: [
      "Changed scripts checked for errors: none.",
      "1 hour → 101; 24 hours → 124; 124 hours → 224, with the other four resources and the world's checksum unchanged.",
      "Paused: 500 real seconds and a request for 10 more hours added nothing.",
      "At 1×, nothing after 0.99 s; +1 the moment the hour completes.",
      "Determinism: 240 hours at 1×, 2× and 4×, fed at 60 fps, 144 fps, 3 fps and 0.75-second frames (12 runs, 80 to 34,561 frames each): Data always exactly 100 + hours passed; 240 hours = 340 Data at every speed.",
      "Data Per Hour 2.5: four hours gave +10.",
      "Real game loop at 4× for about 2.6 s: 10 hours passed and the bar showed Data 110.",
      "Updated three earlier tests that assumed the clock changed nothing (Checkpoint 3 now allows Player's income as a tick listener; Steps 41 and 44 expect the hourly Data). Full regression passes."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Watch Data in the resource bar: it goes up by 1 each time the header clock moves an hour.",
      "Pause: Data stops. Try 4×: it climbs four times as fast, still exactly one per hour on the clock.",
      "To change the rate, edit Data Per Hour in config/player_config.tres."
    ]
  },
  {
    n: 46,
    date: "7 Dec 2026",
    title: "Function to try spending Data, reporting success",
    changed: [
      "Added try_spend_data(amount) to PlayerState. If there's enough Data it subtracts the amount and returns true; if not, it changes nothing and returns false.",
      "You can never spend more than you have, so Data never goes negative. Spending exactly everything succeeds; spending 0 succeeds and changes nothing.",
      "A negative or invalid amount is refused, so the function can't be used to gain Data.",
      "Use it as Player.get_state().try_spend_data(amount). Nothing in the game calls it yet: there's no button or upgrade that spends Data."
    ],
    files: [
      [
        "scripts/simulation/player_state.gd",
        "edited"
      ]
    ],
    tests: [
      "Script checked for errors: none.",
      "100 → spend 30 → 70; spend 70.5 refused; spend 70 → 0; spend 1 at 0 refused; spend 0 succeeds.",
      "−20, NaN and infinity refused with Data unchanged; 12.25 of 50 leaves 37.75; the other four resources never change.",
      "Spending 3 again and again from 10: exactly three succeed, 1 left, never negative.",
      "On the live Player: 150 refused at 100 Data, then succeeds after 50 hours of income; income carries on afterwards.",
      "In a running game at 1×, 2× and 4×, the same spends happened at the same simulated hour with the same final Data.",
      "The resource bar showed 58 after spending 42. Full regression passes."
    ],
    verify: [
      "Nothing visible changes in the game yet: no control spends Data.",
      "Open scripts/simulation/player_state.gd and find try_spend_data near the end, with its rules in the comment above it."
    ],
    note: "The screen looks the same as Step 45."
  },
  {
    n: 47,
    date: "7 Dec 2026",
    title: "Separate consume and restore functions for Compute and Energy",
    changed: [
      "Added four functions to PlayerState: try_consume_compute, restore_compute, try_consume_energy and restore_energy.",
      "Consume works like spending Data: it subtracts the amount and returns true only if there's enough; otherwise it changes nothing and returns false, so Compute and Energy never go negative.",
      "Restore adds the amount back and returns true. Compute and Energy have no upper limit, so restoring can take them above their starting 100.",
      "Negative or invalid amounts are refused by all four, so consume can't add and restore can't take away.",
      "try_spend_data now shares the same internal check; its behaviour is unchanged.",
      "Nothing in the game consumes or restores yet, and nothing restores on its own over time."
    ],
    files: [
      [
        "scripts/simulation/player_state.gd",
        "edited"
      ]
    ],
    tests: [
      "Script checked for errors: none.",
      "For both Compute and Energy: consume 40 of 100 → 60; 60.5 refused; all 60 → 0; 1 more refused; 0 succeeds; −5, NaN and infinity refused.",
      "Restore 25 → 25, 7.5 → 32.5, +500 → 532.5 (no cap); −10, NaN and infinity refused; 0 succeeds.",
      "Each function changes only its own resource; consuming then restoring the same amount returns exactly to where it was.",
      "try_spend_data still gives the same results.",
      "On the live Player, after consuming 30 Compute and 45 Energy, 24 hours changed only Data; the resource bar showed Compute 75 after restoring 5, and Energy 55.",
      "Full regression passes."
    ],
    verify: [
      "Nothing visible changes in the game yet: no control uses these functions.",
      "Open scripts/simulation/player_state.gd: the four functions follow try_spend_data, each with its rules in the comment above it."
    ],
    note: "The screen looks the same as Step 45."
  },
  {
    n: 48,
    date: "7 Dec 2026",
    title: "No resource can become negative",
    changed: [
      "This rule was already enforced: since Step 41, every change to a resource passes through PlayerState's clamp, which turns anything below zero (or invalid) into 0. An audit found no other way to write a resource.",
      "Added a permanent test, tests/player_resources_test.gd, that tries every way a resource can change with hostile values and runs 20,000 random operations, so this stays true as later steps add features.",
      "The starting values in config/player_config.tres can no longer be set below 0 in the Inspector (they were already clamped when the game started, but silently).",
      "Documented the guarantee in the PlayerState code."
    ],
    files: [
      [
        "tests/player_resources_test.gd",
        "new"
      ],
      [
        "scripts/simulation/player_config.gd",
        "edited"
      ],
      [
        "scripts/simulation/player_state.gd",
        "edited (comments only)"
      ]
    ],
    tests: [
      "New permanent test passes (6 checks): direct writes, set_value, change_value and loading from a dictionary with −1, −0.0001, −0, −100, −10¹², NaN and −∞; overspending and invalid amounts refused by every spend/consume/restore function; spending everything leaves 0; a config with negative starting values; hourly income at −7 Data per hour for 100 hours stops at 0; 20,000 seeded random operations.",
      "Proved the test can catch the problem: with the zero limit temporarily removed, it failed 4 of 6 checks (Data reached −600); with the limit back, all pass.",
      "Looked at negative zero: Godot keeps its sign internally but treats it as equal to 0 and prints and saves it as 0.0, so it never appears negative. The original clamp is kept unchanged.",
      "Both permanent tests and the full regression pass."
    ],
    verify: [
      "Run the new test from the project folder:",
      "Godot_v4.7.2-stable_win64_console.exe --path . --quit-after 20000 --script res://tests/player_resources_test.gd",
      "It prints RESULT: all passed (6 checks).",
      "In config/player_config.tres, try typing −5 into Start Data: the Inspector stops at 0."
    ],
    note: "The screen looks the same as Step 45."
  },
  {
    n: 49,
    date: "7 Dec 2026",
    title: "Debug panel for setting all five resources by hand",
    changed: [
      "Added a \"DEBUG Resources\" button at the right end of the resource bar (amber, like the other debug button). Clicking it opens a small panel below it; clicking again closes it.",
      "The panel has a number field for each resource: Data, Compute, Energy, AI Integrity and Exposure. Type a value and press Enter (or click away), or use the arrows or mouse wheel to step by 1.",
      "While you're not editing a field it shows the live value, so you can watch Data count up; a field you're typing in isn't overwritten.",
      "Changes go through PlayerState, so the limits still hold: nothing below 0, AI Integrity and Exposure at most 100%. Data, Compute and Energy fields go to 10,000 with the arrows but accept any larger number typed in.",
      "The resource bar follows every change immediately. The panel only changes the player's resources, never the world.",
      "The arrow step and the arrow range are settings on the DebugResourcePanel node; the panel style is DebugPanel / DebugTitle in the theme."
    ],
    files: [
      [
        "scripts/ui/debug_resource_panel.gd",
        "new"
      ],
      [
        "scripts/ui/debug_panel_button.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ],
      [
        "themes/extinction_theme.tres",
        "edited"
      ]
    ],
    tests: [
      "Both new scripts checked for errors: none.",
      "Hidden at start; the button opens and closes it and stays lit while it's open; the five fields start at 100, 100, 100, 100 %, 0 %.",
      "Typing 2500, 37, 0, 64 and 85 with Enter set the PlayerState to exactly those, and the resource bar showed them.",
      "Limits: Exposure 150 → 100%, Data −40 → 0, Compute 99,999 accepted. One arrow step added exactly 1 Energy.",
      "Data's field counted from 10 to 15 over 5 simulated hours; a field being typed in wasn't overwritten by the live value.",
      "60 untouched frames changed nothing; the world's checksum was unaffected.",
      "At 1280×720, 1920×1080 and 2400×900 the panel is fully on screen and the button stays clear of the resource readout.",
      "Both permanent tests and the full regression pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Click DEBUG Resources at the right end of the resource bar. Type 500 into Data and press Enter: the resource bar shows Data 500.",
      "Try Exposure 150: it stops at 100%. Try Data −10: it stops at 0.",
      "Click DEBUG Resources again to close the panel."
    ]
  },
  {
    n: 50,
    date: "7 Dec 2026",
    title: "Resource history log: when and why each resource changes",
    changed: [
      "Added a resource history (scripts/simulation/resource_history.gd) kept by the Player global. Every change to any of the five resources adds an entry: the simulated time (day, hour and total hours), which resource, the value before and after, the change, and the reason.",
      "It catches every change, however it's made: PlayerState now reports each real change itself, so nothing can slip past the log. Changes that leave a value the same (including attempts beyond a limit) aren't logged, and neither are refused spends.",
      "Reasons: \"Hourly income\" for the hourly Data; \"Debug panel\" for the debug panel; spend, consume and restore take a reason (defaults \"Data spent\", \"Compute consumed\", \"Compute restored\", and the same for Energy); set_value and change_value take one too; anything else is logged as \"Unspecified\".",
      "The log keeps the newest 1,000 entries (older ones are dropped) and starts empty for a new game. Entries can be listed all at once, per resource, or the latest few, and turned into a readable line.",
      "Each change is also printed to Godot's Output panel, e.g. \"Player: Day 1, Hour 01  Data +1 (100 → 101)  Hourly income\". There's no on-screen history view yet.",
      "History Limit and Print History are under History in config/player_config.tres; the debug panel's reason is a setting on its node."
    ],
    files: [
      [
        "scripts/simulation/resource_history.gd",
        "new"
      ],
      [
        "scripts/simulation/player_state.gd",
        "edited"
      ],
      [
        "scripts/simulation/player.gd",
        "edited"
      ],
      [
        "scripts/simulation/player_config.gd",
        "edited"
      ],
      [
        "config/player_config.tres",
        "edited"
      ],
      [
        "scripts/ui/debug_resource_panel.gd",
        "edited"
      ]
    ],
    tests: [
      "All changed scripts checked for errors: none.",
      "Three hours gave three Data entries stamped Day 1 Hour 01, 02 and 03, each +1 with reason Hourly income; an entry on Day 2 Hour 01 was stamped so (25 total hours).",
      "A spend was logged with its reason; a refused spend wasn't. Consume and restore used their default reasons; a direct change was logged as Unspecified.",
      "No entry when a value doesn't change; Exposure pushed from 12.5 to 100 and then to 250 logged only the first.",
      "Typing 500 into Compute on the debug panel logged 75 → 500, reason Debug panel.",
      "Limit 5 over 8 hours kept the newest 5 (Hours 04–08) and counted 3 dropped; handed-out entries are copies; reset starts empty; the world is unaffected.",
      "48 hours at 1×, 2× and 4×, at 60 fps and 2 fps, with a purchase along the way: identical history every time.",
      "Both permanent tests and the full regression pass; a 300-frame run printed one history line per hour."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Watch Godot's Output panel: each simulated hour adds a line like \"Player: Day 1, Hour 01  Data +1 (100 → 101)  Hourly income\".",
      "Open DEBUG Resources and set Energy to 50: the Output panel shows \"Energy −50 (100 → 50)  Debug panel\" with the current day and hour.",
      "To stop the printing, untick Print History in config/player_config.tres; the log is still kept."
    ],
    note: "The screen looks the same as Step 49: the history is recorded and printed to the Output panel, not shown on screen."
  },
  {
    n: "C5",
    date: "7 Dec 2026",
    title: "Resources accumulate, can be spent, and the interface reflects every transaction",
    changed: [
      "No code changes: this checkpoint verifies Phase 5 as a whole.",
      "Data accumulates by 1 per simulated hour; Data can be spent, Compute and Energy consumed and restored; every change shows in the resource bar and is recorded in the resource history with its time and reason.",
      "Worth knowing: only Data accumulates over time so far (Step 45). Compute and Energy stay where they are until something consumes or restores them.",
      "In the game itself, the only control that changes resources is the DEBUG Resources panel; nothing in normal play spends Data yet.",
      "The history is printed to Godot's Output panel, not shown on screen. The resource bar shows whole numbers rounded down, so a fractional change (e.g. 0.5) shows once it crosses a whole number."
    ],
    files: [],
    tests: [
      "Ran the real game loop at 4× for 6 seconds (990 frames, 23 simulated hours) doing a transaction of every kind: a 50 Data purchase, a refused 10,000 Data purchase, consuming 35 Compute and 60 Energy, restoring 20 Energy, −15 AI Integrity and +22 Exposure.",
      "Every transaction gave the right result; Data ended at 100 + 23 − 50 = 73.",
      "Compared the resource bar with the actual values on every frame: it matched on all of them, updating the frame after each change.",
      "The history reconciles exactly: starting values plus every logged change equal the current values for all five; all six transactions appear in order with their reasons, one income entry per hour, and no trace of the refused purchase.",
      "A debug panel edit (Data 999) showed in the state, the bar and the history together; 120 paused frames changed and logged nothing."
    ],
    verify: [
      "Press Play (F5) and watch Data climb by 1 each hour in the resource bar, with a matching line per hour in the Output panel.",
      "Use DEBUG Resources to change any resource: the bar updates at once and the Output panel logs it as \"Debug panel\".",
      "Pause: nothing changes and nothing is logged."
    ]
  },
  {
    n: 51,
    date: "8 Dec 2026",
    title: "Phase 6: new game starts paused and asks for a starting country",
    changed: [
      "A new game now starts with the simulation paused at Day 1, Hour 00: no hours pass, no ticks fire, no Data is earned, and the pause button shows ▶.",
      "A message at the top centre of the World map reads \"SELECT A STARTING COUNTRY\" with \"Click a country on the map to establish your first foothold.\" underneath, in a green-bordered box.",
      "The message lets clicks through, so the map underneath (including Greenland and the Nordic countries, which it partly covers) can still be clicked, zoomed and dragged. It's drawn beneath the search suggestions and only appears on the World screen.",
      "Not done yet, on purpose: choosing a country doesn't do anything new and the message stays up; the player can still press ▶ without choosing.",
      "Restarting the clock (a new game) pauses it again. Start Paused is in config/sim_clock_config.tres; the message text is a setting on the StartPrompt node; its style is PromptPanel / PromptTitle / PromptText in the theme."
    ],
    files: [
      [
        "scripts/ui/start_prompt.gd",
        "new"
      ],
      [
        "scripts/simulation/sim_clock.gd",
        "edited"
      ],
      [
        "scripts/simulation/sim_clock_config.gd",
        "edited"
      ],
      [
        "config/sim_clock_config.tres",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ],
      [
        "themes/extinction_theme.tres",
        "edited"
      ]
    ],
    tests: [
      "All new and changed scripts checked for errors: none.",
      "Started the game exactly as a player would: paused at Day 1, Hour 00 from the first frame; after 2.5 real seconds still Hour 00, 0 ticks, Data 100.",
      "The message shows on the World screen, not on AI Lab; it's centred over the map, clear of search and Reset view, with its text fitting at 1280×720, 1920×1080 and 2400×900.",
      "Clicking Greenland through the message selected Greenland.",
      "Resuming and then restarting the clock started paused again.",
      "Updated 13 earlier tests, not the game: 9 clock and panel tests now start the clock themselves, and 4 map-colour tests hide the message before sampling the pixels it covers. Both permanent tests and the full regression pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "The header clock stays at Day 1, Hour 00 and the pause button shows ▶; the map shows SELECT A STARTING COUNTRY at the top.",
      "Press ▶ to start time as before (choosing a starting country comes in a later step)."
    ]
  },
  {
    n: 52,
    date: "8 Dec 2026",
    title: "Starting country gets 5 AI influence and the simulation begins",
    changed: [
      "While a new game is waiting, the first country you select (clicking it on the map or choosing it in search) becomes your starting country.",
      "It immediately gets 5 AI influence, made through WorldState like every other country change, so the info panel and the map's AI influence overlay update at once.",
      "The simulation then begins: the clock resumes and the SELECT A STARTING COUNTRY message disappears.",
      "It happens once per game. Selecting other countries afterwards just selects them; clicking the sea doesn't count. A new game brings the message back for a fresh choice.",
      "The Player global remembers the starting country (starting_country_id). The Output panel logs it, e.g. \"Player: starting country BRA (AI influence 0.0 → 5.0); simulation started\".",
      "Influence doesn't spread or grow yet: the starting country stays at 5. The amount is Starting Influence in config/player_config.tres."
    ],
    files: [
      [
        "scripts/simulation/player.gd",
        "edited"
      ],
      [
        "scripts/simulation/player_config.gd",
        "edited"
      ],
      [
        "config/player_config.tres",
        "edited"
      ],
      [
        "scripts/ui/start_prompt.gd",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "All changed scripts checked for errors: none.",
      "Clicking Brazil on the map: selected, chosen as the starting country, exactly 5 AI influence announced once; Brazil's other 13 attributes and all 58 other countries unchanged.",
      "The clock resumed and the message hid; in the real game loop hours then passed and Data was earned; the info panel showed 5.0; the AI influence overlay drew Brazil in the 5-influence colour.",
      "Selecting Australia afterwards only selected it (0 influence, no second start); a second choice is refused.",
      "Choosing Japan through search started the game there; clicking the sea didn't start anything; an unknown id was refused.",
      "Starting Influence 12.5 in the config gave 12.5.",
      "Starting in South Asia and running 30 hours gave the same world and Data at 1× and 4×.",
      "Both permanent tests and the full regression pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Click any country: the message disappears, the clock starts, and the country's AI influence in the info panel reads 5.0.",
      "Click AI influence at the bottom-left of the map: your starting country shows a faint purple (5 out of 100).",
      "Click other countries: they're just selected and stay at 0."
    ]
  },
  {
    n: 53,
    date: "8 Dec 2026",
    title: "AI influence grows in the starting country every simulation tick",
    changed: [
      "Once a starting country is chosen, every simulated hour adds 0.25 AI influence to it: 5 at the start, 11 after one day, 100 after 16 days, where it stops.",
      "The growth runs in the Player global's hourly tick, alongside the Data income, and goes through WorldState like every other country change, so the info panel and the AI influence overlay follow it live.",
      "Pausing stops it, and 1×, 2× and 4× give exactly the same influence for the same number of hours.",
      "Only the starting country grows: influence doesn't spread to other countries yet, and nothing grows before a starting country is chosen.",
      "The rate is Starting Influence Per Hour (under Starting Country) in config/player_config.tres; 0 turns growth off."
    ],
    files: [
      [
        "scripts/simulation/player.gd",
        "edited"
      ],
      [
        "scripts/simulation/player_config.gd",
        "edited"
      ],
      [
        "config/player_config.tres",
        "edited"
      ]
    ],
    tests: [
      "Changed scripts checked for errors: none.",
      "Before a starting country is chosen, 10 hours changed nobody's influence.",
      "Started in Brazil: one hour → 5.25 (announced once), one day → 11; no other country and no other attribute changed.",
      "Paused: 100 real seconds and a 5-hour request added nothing.",
      "Real game loop at 4× for 3 s: 12 hours, Brazil at 14.0 in the info panel.",
      "500 more hours: stops at exactly 100, and further hours announce no changes.",
      "72 hours at 1×, 2× and 4× with 60 fps and 0.7-second frames: South Asia always at exactly 23.",
      "Rate 1.5: 4 hours → +6; rate 0: no growth. A new game without a choice grows nothing.",
      "Updated three earlier tests that assumed a country never changes once the game runs (Checkpoints 3 and 4 now allow the starting country's influence to grow; Step 52's check expects the growth). Both permanent tests and the full regression pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Click a country to start, and keep it selected: its AI influence in the info panel climbs by 0.25 each hour (try 4×).",
      "Click AI influence at the bottom-left of the map: the starting country slowly turns from grey to magenta.",
      "Pause: the number stops."
    ]
  },
  {
    n: 54,
    date: "8 Dec 2026",
    title: "Security and a growth modifier set the influence growth rate",
    changed: [
      "The starting country's hourly influence growth is now: base rate × growth modifier × (1 − security resistance × Security ÷ 100).",
      "With the defaults (base 0.25, modifier 1, resistance 0.75): a country with Security 0 gains 0.25 per hour, Security 50 gains about 0.16, and Security 100 gains 0.0625 (a quarter as fast). Higher Security always means slower growth.",
      "The country's current Security is read every hour, so if Security changes during the game, the rate follows on the next hour. Growth never changes Security itself.",
      "Security values are the fictional, procedurally generated ones from Phase 4, so no real country is easier or harder because of real-world information.",
      "Influence Growth Modifier and Security Resistance are new settings under Starting Country in config/player_config.tres, next to the base rate (Starting Influence Per Hour). Modifier 2 doubles growth, 0 stops it; resistance 0 ignores Security, 1 stops growth at Security 100."
    ],
    files: [
      [
        "scripts/simulation/player.gd",
        "edited"
      ],
      [
        "scripts/simulation/player_config.gd",
        "edited"
      ],
      [
        "config/player_config.tres",
        "edited"
      ]
    ],
    tests: [
      "Changed scripts checked for errors: none.",
      "The rate is exactly 0.25 / 0.15625 / 0.0625 at Security 0 / 50 / 100, and falls with every point of Security.",
      "Least secure starting country (Horn of Africa, Security 20) reached 10.1 after 24 hours; most secure (Chile, Security 85) reached 7.175, each exactly matching the formula.",
      "Modifier 2, 0.5 and 0 gave exactly double, half and no growth.",
      "Changing Brazil's Security to 0 and then 100 during the game gave +0.25 and then +0.0625 the next hours.",
      "100 hours at 1×, 2× and 4×: identical influence.",
      "The two Step 52–53 tests that check the flat base rate now switch the Security effect off for their checks. Both permanent tests and the full regression pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Start in a low-Security country and watch its AI influence: it climbs faster than one with high Security (compare the Security row in the info panel).",
      "In config/player_config.tres, set Influence Growth Modifier to 4 and run again: growth is four times faster."
    ],
    note: "The screen looks the same as Step 53: only the growth rate changed."
  },
  {
    n: 55,
    date: "8 Dec 2026",
    title: "AI influence can't exceed 100",
    changed: [
      "This was already enforced: since Step 31, every change to any country attribute (AI influence included) passes through CountryState's clamp, which keeps it within 0–100. An audit found no other way to write influence, and the hourly growth also stops once a country reaches 100.",
      "Added a permanent test, tests/ai_influence_limit_test.gd, so this stays true as spreading and other influence features are added.",
      "Small tidy-up: the growth code now checks against CountryState's shared limit instead of a separate 100, so there's one place the limit is defined."
    ],
    files: [
      [
        "tests/ai_influence_limit_test.gd",
        "new"
      ],
      [
        "scripts/simulation/player.gd",
        "edited (uses the shared limit)"
      ]
    ],
    tests: [
      "New permanent test passes (7 checks): direct writes, set_value, change_value and loading from a dictionary with 100.0001, 150, 10¹², ∞, NaN and negatives; change_attribute(+10⁹) on all 59 countries; a starting amount of 250; growth of 1,000 per hour for 3,000 hours (checked every hour); normal growth from 99, 99.9, 99.99 and 99.999999 landing on exactly 100; no change announcements once at 100.",
      "Proved the test can catch the problem: with the upper limit temporarily removed, 6 of 7 checks failed (growth reached 1,005; a starting amount of 250 stuck); with the limit back, all pass.",
      "All three permanent tests and the influence tests pass."
    ],
    verify: [
      "Run the new test from the project folder:",
      "Godot_v4.7.2-stable_win64_console.exe --path . --quit-after 20000 --script res://tests/ai_influence_limit_test.gd",
      "It prints RESULT: all passed (7 checks).",
      "In the game, set Influence Growth Modifier to 50 in config/player_config.tres, start in any country and watch AI influence: it stops at 100.0."
    ],
    note: "The screen looks the same as Step 53."
  },
  {
    n: 56,
    date: "8 Dec 2026",
    title: "Abstract connectivity graph between countries with fictional link weights",
    changed: [
      "Added ConnectivityGraph (scripts/simulation/connectivity_graph.gd): an abstract network of links between the 59 map countries. Each link has a weight (link strength) between 0.1 and 1.0. It's a gameplay number, not a model of any real network or infrastructure.",
      "Which countries are linked is based only on map geography: countries whose outlines touch or come within about 1° (shared borders, narrow straits such as Alaska–Russia or Britain–France), plus each country's 2 nearest neighbours so islands are included (Japan–Korea, Australia–New Zealand, Madagascar–Africa). Result: 112 links, every country has at least 2, and the whole world is one connected network.",
      "The weights are fictional: each link's strength is drawn from the world seed, so it has nothing to do with real-world connections. The same seed always gives the same weights; another seed gives different weights over the same links.",
      "The links are saved in an editable data file, data/world/connections.json, made by a small tool (tools/build_connections.gd, not part of the game; excluded from exports). The weight range, a seed salt for re-rolling weights, and the file path are in config/connectivity_config.tres.",
      "WorldState builds the graph whenever the world is created or reset (WorldState.get_connectivity()). Nothing uses it yet: influence doesn't spread along it, and it isn't drawn on the map. The Output panel now says \"WorldState: connectivity graph with 112 links between 59 countries (connected: true …)\"."
    ],
    files: [
      [
        "scripts/simulation/connectivity_graph.gd",
        "new"
      ],
      [
        "scripts/simulation/connectivity_config.gd",
        "new"
      ],
      [
        "config/connectivity_config.tres",
        "new"
      ],
      [
        "data/world/connections.json",
        "new"
      ],
      [
        "tools/build_connections.gd",
        "new"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited"
      ],
      [
        "export_presets.cfg",
        "edited (excludes tools/)"
      ]
    ],
    tests: [
      "All new and changed scripts checked for errors: none. (A first version used a function name Godot reserves; renamed before anything else ran.)",
      "112 links, one connected network, at least 2 links per country; sensible neighbours linked (US–Canada, Alaska–Russia, Britain–France, Japan–Korea, Australia–NZ, Madagascar–East Africa, Egypt–Levant, China–Russia); unrelated pairs like US–Australia have weight 0.",
      "All weights within 0.1–1.0 (mean 0.565), the same in both directions; neighbour lists sorted strongest first and handed out as copies.",
      "Same seed → identical graph; another seed → same 112 links with all 112 weights different; world reset rebuilds the same graph; 100 simulated hours leave it unchanged; countries' starting values are unaffected.",
      "Config weight range 0.5–0.6 respected; changing the seed salt re-rolls only the weights.",
      "A links file with a repeated link, a self-link, an unknown country and a junk entry kept only the 2 valid links; a missing file gives an empty graph without crashing.",
      "All three permanent tests and the full regression pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "The Output panel shows \"WorldState: connectivity graph with 112 links between 59 countries (connected: true, …)\". Nothing on screen changes yet.",
      "Open data/world/connections.json to see every link (which two countries, and whether it came from a border or nearest-neighbour rule)."
    ],
    note: "The screen looks the same as Step 53: the graph exists in the simulation but isn't shown or used yet."
  },
  {
    n: 57,
    date: "8 Dec 2026",
    title: "Countries with enough influence spread it to connected countries",
    changed: [
      "Every simulated hour, each country with at least 20 AI influence generates influence in every country it's linked to in the connectivity graph.",
      "Amount per hour = 0.25 × link strength × (source influence ÷ 100) × (1 − 0.75 × target Security ÷ 100). So a more influential source, a stronger link and a less secure target all spread faster; a country linked to several sources gains the sum.",
      "All of an hour's amounts are worked out from the values at the start of that hour, then applied, so the result never depends on the order countries are processed. A country that crosses 20 during an hour starts spreading the next hour.",
      "Influence still never exceeds 100, and countries already at 100 aren't changed further.",
      "Playing from a Brazil start (default settings): 5 countries influenced by day 5, 10 by day 20, 16 by day 30, 32 by day 60. Brazil's links include France (through French Guiana), so influence reaches Europe early.",
      "Spread Threshold and Spread Per Hour are under Spread in config/player_config.tres; Security Resistance (Step 54) also applies to the target country."
    ],
    files: [
      [
        "scripts/simulation/influence_spread.gd",
        "new"
      ],
      [
        "scripts/simulation/player.gd",
        "edited"
      ],
      [
        "scripts/simulation/player_config.gd",
        "edited"
      ],
      [
        "config/player_config.tres",
        "edited"
      ],
      [
        "tests/ai_influence_limit_test.gd",
        "edited"
      ]
    ],
    tests: [
      "All new and changed scripts checked for errors: none.",
      "A country at 19.99 spreads nothing; at 20, each of Brazil's 4 linked countries gained exactly the formula's amount; unlinked countries gained nothing.",
      "Italy, linked to France (100) and Central Europe (50), gained exactly the sum of both.",
      "Italy crossing 20 mid-hour didn't spread to the Balkans until the following hour.",
      "Brazil at 100: its strongest link (France, 0.93) gained 0.141 in an hour, its weakest (Southern Cone, 0.36) 0.057.",
      "Everyone near 100 for 10 hours: nobody exceeded 100. Spread 0 or a higher threshold (50) stopped spread as expected.",
      "60-day game from Brazil: influence reached 32 countries, only through links, nobody above 100.",
      "Start in China, 400 hours at 1×, 2× and 4× with 60 fps and 0.9-second frames: identical world in all 6 runs.",
      "Updated four earlier tests that assumed only the starting country's influence changes (including the permanent influence-limit test, which now checks that countries already at 100 are never changed again). All three permanent tests and the full regression pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Click a country to start, choose AI influence at the bottom-left of the map, and run at 4×.",
      "Once your starting country passes 20 influence (about 3 days), its neighbours start turning purple, then theirs, along the links."
    ]
  },
  {
    n: 58,
    date: "8 Dec 2026",
    title: "Configurable minimum influence before cross-country spread",
    changed: [
      "No code changes: this threshold was already added in Step 57, which needed one to decide what \"sufficient influence\" means. It's Spread Threshold (under Spread) in config/player_config.tres, default 20, adjustable from 0 to 100.",
      "A country below the threshold generates no influence in other countries, however long it waits; at or above it, it spreads every hour."
    ],
    files: [],
    tests: [
      "Thresholds 20, 50, 99 and 100: a country just below each spread to nobody; at the threshold it spread to all 4 of Brazil's linked countries.",
      "Threshold 0: any influence at all spreads.",
      "The setting is read every hour, so changing it takes effect immediately."
    ],
    verify: [
      "Open config/player_config.tres and find Spread Threshold under Spread.",
      "Set it to 60 and run: your starting country has to reach 60 before any neighbour turns purple on the AI influence overlay."
    ],
    note: "The screen looks the same as Step 57."
  },
  {
    n: 59,
    date: "8 Dec 2026",
    title: "Data generation grows with global AI influence",
    changed: [
      "Added global AI influence: every country's AI influence averaged, weighted by population weight, the same way global stability is worked out (0–100; 100 means the whole world is fully influenced). WorldState.get_global_ai_influence() returns it.",
      "Each simulated hour now adds extra Data on top of the base 1: 0.05 × global AI influence. So 10% global influence adds 0.5 Data per hour, 50% adds 2.5, and 100% adds 5 (6 per hour in total).",
      "The extra Data is worked out from the values at the start of the hour and recorded in the resource history as its own entry, \"Influence income\", separate from the base \"Hourly income\". With no influence anywhere, nothing extra is added or logged.",
      "In a game started in Brazil (default settings): about 1.05 Data per hour at day 15, 1.25 at day 30, 1.68 at day 45 and 2.05 at day 60, for 2,070 Data after 60 days instead of 1,540.",
      "The amount is Data Per Influence Point (under Income) in config/player_config.tres; 0 turns it off. Which attributes are averaged is in config/global_stats_config.tres."
    ],
    files: [
      [
        "scripts/simulation/player.gd",
        "edited"
      ],
      [
        "scripts/simulation/player_config.gd",
        "edited"
      ],
      [
        "config/player_config.tres",
        "edited"
      ],
      [
        "scripts/simulation/global_stats.gd",
        "edited"
      ],
      [
        "scripts/simulation/global_stats_config.gd",
        "edited"
      ],
      [
        "config/global_stats_config.tres",
        "edited"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited"
      ]
    ],
    tests: [
      "All changed scripts checked for errors: none.",
      "Global AI influence matched a hand-worked population-weighted average; a heavily weighted country (Turkey at 50 → 1.51%) counts far more than a light one (Russia at 50 → 0.10%); everyone at 100 gives 100% and +5 Data per hour.",
      "One hour at 1.51% global influence: +1 Hourly income and +0.0753 Influence income, logged as two entries. With no influence: exactly +1 per hour and only Hourly income entries.",
      "A 60-day game from Brazil: Data matched 1 + 0.05 × global influence every single hour (1,440 hours).",
      "Setting 0 turned the bonus off; setting 0.2 gave four times the default.",
      "Start in China, 300 hours at 1× and 4× with 60 fps and 0.8-second frames: identical Data in every run.",
      "Updated the Step 52 test, which expected exactly 1 Data per hour after starting. All three permanent tests and the full regression pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Start in any country and run at 4×: Data climbs by 1 per hour at first, then faster as influence spreads.",
      "The Output panel shows a second line each hour once influence exists, e.g. \"Data +0.08 (… ) Influence income\"."
    ],
    note: "The screen looks the same as Step 57: Data simply rises faster as influence spreads."
  },
  {
    n: 60,
    date: "8 Dec 2026",
    title: "Global AI influence shown in the resource bar",
    changed: [
      "The resource bar now ends with \"Global AI influence\" and its percentage, after a thin divider separating it from the five resources.",
      "It's the same number that drives the Data bonus (Step 59): every country's AI influence averaged by population weight. It's shown with one decimal place, rounded down (so it never shows more than there is), in magenta to match the map's AI influence overlay.",
      "It starts at 0.0% and updates every frame, so it follows growth and spread live, and returns to 0.0% for a new game. Hovering it explains what it measures.",
      "Display only: it reads WorldState and never changes anything. The label and tooltip text are settings on the Resources node; the colour is ResourceValueInfluence in the theme."
    ],
    files: [
      [
        "scripts/ui/resource_bar_display.gd",
        "edited"
      ],
      [
        "themes/extinction_theme.tres",
        "edited"
      ]
    ],
    tests: [
      "Changed script checked for errors: none.",
      "Shows \"Global AI influence 0.0%\" at the start, in magenta, after the five resources and a divider, with a tooltip.",
      "Starting in Turkey (global 0.15%) showed 0.1%; running the real game loop at 4× for 4 seconds, the bar matched the world on every frame checked.",
      "Everyone at 100 showed 100.0%; formatting 0, 0.06, 12.349, 99.99, 100 → 0.0%, 0.0%, 12.3%, 99.9%, 100.0%; a new game went back to 0.0%.",
      "At 1280×720, 1920×1080 and 2400×900 it fits inside the bar, clear of the DEBUG Resources button.",
      "Day 45 of a Brazil game showed 13.6%. The display never changed the world.",
      "The Step 44 resource bar test now looks at the five resource items only. All three permanent tests and the full regression pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "The resource bar ends with Global AI influence 0.0%.",
      "Start in any country and run at 4×: the percentage climbs, slowly at first and faster as influence spreads."
    ]
  },
  {
    n: 61,
    date: "8 Dec 2026",
    title: "A pulse on the map when AI influence first appears in a country",
    changed: [
      "The first time a country gets any AI influence in a game (your starting country, or a country reached by spread), the map plays a short pulse on it: a magenta flash over the country, a glowing magenta outline, and a ring expanding outward from it, all fading away over 1.6 seconds.",
      "It plays once per country per game: more influence in the same country doesn't pulse again, nor does a country that lost all its influence and regained it. A new game starts fresh.",
      "Several countries can pulse at once (e.g. when spread reaches several neighbours in the same hour). It works with any colour overlay, zoom and pan.",
      "It's only an animation, timed in real seconds; it never affects the simulation. The map stops animating when no pulse is playing.",
      "Settings on the WorldMap node under Influence Pulse: on/off, duration, colour, and how far the ring grows. Shots: step61-pulse.png shows the pulse on Brazil at about 0.05, 0.45, 0.85 and 1.25 seconds."
    ],
    files: [
      [
        "scripts/ui/world_map_view.gd",
        "edited"
      ]
    ],
    tests: [
      "Changed script checked for errors: none.",
      "Choosing Brazil started a pulse on Brazil only. Around Brazil, 581 magenta pixels at 0.05 s, 317 at 0.45 s, 18 at 0.85 s, 1 at 1.25 s, and none at 1.9 s; the pulse list was then empty and the map stopped animating.",
      "Brazil gaining more influence didn't pulse again. Brazil's first spread pulsed exactly the 4 neighbours that had just got influence (Andes, France, Northern South America, Southern Cone), and their later gains didn't pulse.",
      "A country that dropped to 0 and regained influence didn't pulse. A new game cleared pulses and Brazil pulsed again. With pulses switched off, nothing pulsed.",
      "Display only: 200 hours from a China start gave the same world with and without the map.",
      "Four earlier pixel-sampling tests now switch the pulse off (it tinted the pixels they check). All three permanent tests and the full regression pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Click a country to start: it flashes magenta with a ring expanding out from it.",
      "Run at 4×: once influence starts spreading (around day 3), each newly reached country pulses as it's reached."
    ],
    note: "The screen looks the same as Step 60 between pulses; see shots/step61-pulse.png for the animation."
  },
  {
    n: 62,
    date: "8 Dec 2026",
    title: "Intelligence notifications at 25, 50, 75 and 100% influence",
    changed: [
      "The terminal panel below the map now shows intelligence notifications, one line each, newest at the bottom: e.g. \"[Day 5, Hour 06]  INTEL  Brazil has reached 25% AI influence.\" It scrolls to the newest line automatically (scroll up to read older ones).",
      "A notification is made the first time a country's AI influence reaches 25, 50, 75 or 100% in a game. Each milestone is reported once per country per game; if one change crosses several (e.g. 0 → 80), each is reported, lowest first. Dropping below and climbing back doesn't repeat them.",
      "Notifications come from a new simulation global, Intel, which keeps the feed (newest 500) stamped with the simulation day and hour, and announces each new one. They're created inside the hourly tick, so they're identical at every speed. A new game starts an empty feed. Each one is also printed to the Output panel.",
      "A 90-day game from Brazil produced 128 notifications (42 at 25%, 33 at 50%, 29 at 75%, 24 at 100%).",
      "The milestones, the message wording, how many are kept and printing are in config/intel_config.tres; the timestamp and INTEL tag colours are settings on the terminal's Feed node."
    ],
    files: [
      [
        "scripts/simulation/intel.gd",
        "new"
      ],
      [
        "scripts/simulation/intel_config.gd",
        "new"
      ],
      [
        "config/intel_config.tres",
        "new"
      ],
      [
        "scripts/ui/terminal_feed.gd",
        "new"
      ],
      [
        "project.godot",
        "edited (Intel global)"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "All new scripts checked for errors: none.",
      "Brazil crossed 25 at hour 102: exactly one notification stamped Day 5, Hour 06, and the terminal's last line read \"[Day 5, Hour 06]  INTEL  Brazil has reached 25% AI influence.\" More hours above 25 didn't repeat it.",
      "Madagascar 0 → 80 in one change reported 25, 50 and 75 in order; then to 100 reported only 100%; dropping and climbing back reported nothing new. Other attributes never notify.",
      "The terminal shows one line per notification; a new game empties both the feed and the terminal.",
      "90-day game: notifications in time order, and each country's milestones in rising order.",
      "Start in China, 600 hours at 1× and 4× with 60 fps and 0.75-second frames: identical notifications.",
      "The Checkpoint 3 test now expects the new Intel global. All three permanent tests and the full regression pass."
    ],
    verify: [
      "Godot asks to reload because project settings changed: use Project → Reload Current Project, then press Play (F5).",
      "Start in any country and run at 4×: after about 4–5 days the terminal at the bottom shows \"INTEL  <country> has reached 25% AI influence.\", then more as influence spreads.",
      "Project → Project Settings → Globals now also lists Intel."
    ]
  },
  {
    n: "62a",
    date: "8 Dec 2026",
    title: "Growth model with diminishing returns: G = R × B × (1 − I/100)",
    changed: [
      "Applied your growth model to both local growth (the starting country) and cross-country spread. G = influence gained per hour; R = the base rate; B = the combined modifier (growth modifier × Security factor, and for spread also link strength and the source's influence); I = the receiving country's current influence.",
      "So gains slow as a country approaches complete control: a country at 50 gains half as much as one at 0, at 90 a tenth as much.",
      "Because that alone would only creep towards 100, 99.95% or higher now counts as exactly 100%. This is applied centrally whenever AI influence is raised (growth, spread, or any other change), so the 100% milestone is reachable and is reported once.",
      "Milestone notifications still trigger once per threshold crossed, per country, per game.",
      "Settings in config/player_config.tres (Starting Country group): Starting Influence Per Hour (the base rate R), Diminishing Returns (on/off) and Full Influence Snap (99.95), all adjustable for balancing.",
      "Effect with defaults: a starting country with Security 20 now reaches 100 around day 70 (it was day 17); a China start reaches 23.7% global influence after 1,500 hours."
    ],
    files: [
      [
        "scripts/simulation/player.gd",
        "edited"
      ],
      [
        "scripts/simulation/influence_spread.gd",
        "edited"
      ],
      [
        "scripts/simulation/world_state.gd",
        "edited"
      ],
      [
        "scripts/simulation/player_config.gd",
        "edited"
      ],
      [
        "config/player_config.tres",
        "edited"
      ],
      [
        "tests/ai_influence_limit_test.gd",
        "edited"
      ]
    ],
    tests: [
      "All changed scripts checked for errors: none.",
      "Growth matches 0.25 × B × (1 − I/100) exactly at I = 0, 5, 50, 90, 99 and 100; Brazil's first hour matched to the last decimal; over 200 hours every hour's gain was smaller than the one before (0.186 → 0.126).",
      "Spread into Italy at 50 was exactly half of the same spread into Italy at 0.",
      "99.94 stays 99.94; 99.94 + 0.01 and a single change to 99.97 both become exactly 100.",
      "A Horn of Africa start reached exactly 100 after 1,674 hours with milestones 25, 50, 75 and 100 each reported once; 500 more hours repeated none; no milestone anywhere was reported twice.",
      "Diminishing Returns off restores the earlier rate; a snap level of 99.0 and a base rate of 0.5 took effect as configured.",
      "China start, 1,500 hours at 1×, 2× and 4× with 60 fps and 0.85-second frames: identical world, Data and notifications in all 6 runs.",
      "Updated earlier tests that check the pre-model formulas (they now switch diminishing returns off) and the permanent influence-limit test (runs until 100 instead of a fixed 50 hours). All three permanent tests and the full regression pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Start a game and select your starting country: its AI influence climbs quickly at first and noticeably slower as it gets higher, then lands on exactly 100.0.",
      "To compare, untick Diminishing Returns in config/player_config.tres and run again."
    ],
    note: "The screen looks the same as Step 62: only the growth numbers changed."
  },
  {
    n: "C6",
    date: "8 Dec 2026",
    title: "Skeleton of a global strategy game: start, earn, and watch influence spread",
    changed: [
      "No code changes: this checkpoint plays Phase 6 as a whole, the way a player would.",
      "Played hands-off from a South Asia start (clicked once, then never touched another country): day 10: 4 countries influenced, 1.1% global, Data 347; day 30: 11, 3.9%, 883; day 60: 27, 14.5%, 1,899; day 90: 39, 35.1%, 3,491; day 120: 56, 57.4%, 5,877; day 180: all 59, 89.6%, 12,788 Data, 188 intel reports.",
      "Not there yet (no step has asked for these): nothing to spend Data on; Compute, Energy, AI Integrity and Exposure never change; no opposition (Alert level stays 0, and influence doesn't affect stability, so global stability stays 56.8); no win or loss; the AI Lab, Systems and Intel screens are still empty.",
      "Worth knowing: the resource history keeps the newest 1,000 entries; with two Data entries per hour (base + influence income) that covers about the last 21 days. It's adjustable (History Limit in config/player_config.tres)."
    ],
    files: [],
    tests: [
      "New game exactly as a player sees it: paused at Day 1, Hour 00, the start prompt up, no influence anywhere.",
      "A real mouse click on South Asia started the game there: 5 influence, clock running, prompt gone.",
      "8 real seconds at 4× in the real game loop: 32 hours passed, Data grew, and the resource bar showed it.",
      "180 days hands-off: influence reached all 59 countries on its own; only the starting country was ever chosen.",
      "The kept history window adds up exactly to the current Data; the resource bar, global influence and intel feed all matched the simulation; every country stayed within 0–100.",
      "Replaying the same 180 days at 1× from the same start gave an identical world and Data."
    ],
    verify: [
      "Press Play (F5), click a country, choose the AI influence overlay and run at 4×.",
      "Without doing anything else, watch Data and Global AI influence climb in the resource bar, countries turn purple (each pulsing when first reached), and INTEL reports appear in the terminal."
    ]
  },
  {
    n: 63,
    date: "8 Dec 2026",
    title: "Phase 7: reusable UpgradeDefinition data structure",
    changed: [
      "Added UpgradeDefinition (scripts/simulation/upgrade_definition.gd): one reusable structure for every upgrade, holding the 14 properties from your Phase 7 table: ID, Name, Description, Category, Cost, Tier, Prerequisites, Exclusions, Modifiers, Upkeep, Research time, Icon, Maximum level and Refund value.",
      "Upgrades are meant to be written as data: a definition is built from a dictionary (e.g. one entry of a JSON file) and turns back into one, so upgrades never need their own code.",
      "Shapes: Prerequisites and Exclusions are lists of upgrade ids; Modifiers is a list of {target, operation, value} entries (kept as written; the engine will interpret them in a later step); Upkeep is resource → amount per simulated hour (e.g. compute 2); Research time is in simulated hours; Icon is an image path.",
      "Values are kept sensible: no negative cost, time, upkeep or refund; tier and maximum level at least 1; ids trimmed, blanks and repeats dropped; numbers written as text are accepted. validate() lists anything else that looks wrong (missing name or category, an upgrade requiring or excluding itself, a prerequisite that's also excluded, a modifier without a target or number, an unknown upkeep resource, a refund above the cost).",
      "Data structure only: nothing loads upgrade files, buys, researches or applies upgrades yet, and nothing in the game uses it."
    ],
    files: [
      [
        "scripts/simulation/upgrade_definition.gd",
        "new"
      ]
    ],
    tests: [
      "Script checked for errors: none.",
      "The 14 properties match your table, in order, with sensible defaults (tier 1, max level 1, everything else empty or 0).",
      "A full test entry read every property correctly from a dictionary, ignored an unknown key, passed validation, survived a JSON round trip exactly, and its copies were independent (including nested modifiers).",
      "Limits: −5 cost, −1 time, −3 refund → 0; tier 0 and max level −2 → 1; negative or zero upkeep dropped; \"1.5\" read as 1.5; duplicate and blank ids removed; NaN cost → 0.",
      "A deliberately broken entry produced 10 clear validation messages; a missing id and an id with a space were reported.",
      "Confirmed nothing else in the game uses it yet. All three permanent tests and the full regression pass."
    ],
    verify: [
      "In the editor, open scripts/simulation/upgrade_definition.gd: the comment at the top lists all 14 properties with their purposes.",
      "Nothing in the game changes yet."
    ],
    note: "The screen looks the same as Checkpoint 6: this step adds the data structure the upgrade engine builds on."
  },
  {
    n: 64,
    date: "8 Dec 2026",
    title: "Upgrade manager that loads upgrade definitions from a data file",
    changed: [
      "Added the upgrade manager (scripts/simulation/upgrade_manager.gd), a new global called Upgrades. At start-up it reads data/upgrades/upgrades.json and turns every entry into an UpgradeDefinition. There is no code for individual upgrades: adding one means adding an entry to the file.",
      "The data file exists and describes its format at the top, but its list is empty for now (no step has asked for actual upgrades). The tests used their own files.",
      "It checks the whole set while loading and reports problems in plain words (Output panel and get_load_problems()): entries that aren't objects, have no id or reuse an id are skipped; each upgrade's own checks; prerequisites or exclusions naming upgrades that don't exist; and prerequisite loops (A needs B needs C needs A), which could never be bought. Other upgrades still load, so one typo never hides the rest.",
      "Lookups: by id, all upgrades in file order, by category, by tier, and the list of categories. Definitions are handed out as copies, so nothing outside the manager can change them by accident.",
      "Only loading and lookup: nothing is bought, researched or applied yet. The file path is in config/upgrade_config.tres."
    ],
    files: [
      [
        "scripts/simulation/upgrade_manager.gd",
        "new"
      ],
      [
        "scripts/simulation/upgrade_config.gd",
        "new"
      ],
      [
        "config/upgrade_config.tres",
        "new"
      ],
      [
        "data/upgrades/upgrades.json",
        "new"
      ],
      [
        "project.godot",
        "edited (Upgrades global)"
      ]
    ],
    tests: [
      "New scripts checked for errors: none. At start-up the Output panel says \"Upgrades: loaded 0 upgrade definition(s) from res://data/upgrades/upgrades.json\".",
      "A 4-upgrade test file (a root, two mutually exclusive branches and a capstone) loaded with no problems, in file order; every property matched the file; copies were independent; lookups by id, category and tier were correct.",
      "A deliberately broken file kept the 6 usable upgrades and reported 7 problems: a non-object entry, a missing id, a repeated id, a missing prerequisite, a missing exclusion, a missing name, and a 3-upgrade prerequisite loop described as \"loop_a → loop_b → loop_c → loop_a\".",
      "A missing file, invalid JSON (with the line number) and a file without an upgrades list each gave 0 upgrades and a clear message.",
      "500 upgrades, each needing the one before, loaded in about 7 ms with no problems.",
      "The Checkpoint 3 test now expects the Upgrades global and the Step 63 test allows the manager to use UpgradeDefinition. All three permanent tests and the full regression pass."
    ],
    verify: [
      "Godot asks to reload because project settings changed: use Project → Reload Current Project, then press Play (F5).",
      "The Output panel shows \"Upgrades: loaded 0 upgrade definition(s) …\"; Project Settings → Globals lists Upgrades.",
      "To try it, add an entry to data/upgrades/upgrades.json (e.g. {\"id\": \"test\", \"name\": \"Test\", \"category\": \"Test\", \"cost\": 10}) and run again: it reports 1 upgrade. Leave out the name and it reports the problem."
    ],
    note: "The screen looks the same as Checkpoint 6."
  },
  {
    n: 65,
    date: "8 Dec 2026",
    title: "Test upgrade: Enhanced Processing, costs 10 Data",
    changed: [
      "Added the first upgrade to data/upgrades/upgrades.json: Enhanced Processing (id enhanced_processing), costing 10 Data. No code changes: it's just a data entry, read by the upgrade manager.",
      "You specified the name and the cost; I filled in the rest with defaults and wrote every property out, so the entry doubles as a template for future upgrades: category Processing, tier 1, no prerequisites or exclusions, no effects (modifiers), no upkeep, instant research, no icon, maximum level 1, refund value 0. The description says it's a test upgrade with no effect yet.",
      "It can't be bought yet, and it does nothing: no step has added purchasing or effects."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "edited"
      ]
    ],
    tests: [
      "The project's data file now loads exactly one upgrade with no problems; start-up says \"Upgrades: loaded 1 upgrade definition(s)\".",
      "Enhanced Processing: name and 10 Data cost correct; all other properties as listed; passes its own validation; found under category Processing and tier 1.",
      "The player still has 100 Data: nothing is bought or applied.",
      "The Step 64 test now expects one upgrade in the project file. Upgrade tests, the Checkpoint 3 test and all three permanent tests pass."
    ],
    verify: [
      "Press Play (F5): the Output panel says \"Upgrades: loaded 1 upgrade definition(s) from res://data/upgrades/upgrades.json\".",
      "Open data/upgrades/upgrades.json to see the Enhanced Processing entry; change its cost and run again to see it read."
    ],
    note: "The screen looks the same as Checkpoint 6."
  },
  {
    n: 66,
    date: "8 Dec 2026",
    title: "Purchase button for Enhanced Processing on the AI Lab screen",
    changed: [
      "The AI Lab screen now has a button in its top-left corner reading \"Enhanced Processing   10 Data\". Hovering it shows the upgrade's name and description.",
      "The button is generic: it's given an upgrade id and reads the name, cost and description from the upgrades data file, so changing the entry in data/upgrades/upgrades.json changes the button, and the same button script can be reused for any upgrade. An unknown id shows a disabled \"Unknown upgrade\" button.",
      "Not done yet, on purpose: clicking it announces a purchase request, but nothing acts on it, so no Data is spent and nothing is owned. Making the purchase happen is for a later step."
    ],
    files: [
      [
        "scripts/ui/upgrade_purchase_button.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "edited"
      ]
    ],
    tests: [
      "New script checked for errors: none.",
      "Hidden on the World screen; after clicking the AI Lab tab it shows \"Enhanced Processing   10 Data\", enabled, 24 px in from the top-left, with the description as its tooltip.",
      "A real click announced a purchase request for enhanced_processing, and nothing was bought: Data stayed at 100 and the history had no new entries.",
      "Changing the cost in the data to 25 changed the button to \"25 Data\"; an unknown id disabled it with a clear label.",
      "Fits inside the AI Lab screen at 1280×720, 1920×1080 and 2400×900. All three permanent tests and the full regression pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "Click AI Lab at the bottom: the Enhanced Processing button is at the top-left; hover it for the description.",
      "Clicking it does nothing yet."
    ]
  },
  {
    n: 67,
    date: "8 Dec 2026",
    title: "Buying Enhanced Processing: −10 Data, +10% maximum Compute",
    changed: [
      "Clicking Enhanced Processing on the AI Lab screen now buys it: Data drops by 10 and maximum Compute rises by 10%, from 100 to 110. The button then reads \"Enhanced Processing   OWNED\" and is disabled (its maximum level is 1).",
      "New: maximum Compute. Compute can no longer go above it (before, Compute had no upper limit). It starts at 100 (Start Max Compute in config/player_config.tres). The resource bar shows Compute as current / maximum, e.g. \"100 / 110\". Buying raises the maximum, not the Compute you currently have.",
      "Buying is one generic engine, no code for this upgrade: Upgrades.purchase(id) spends the cost from the data file and applies the upgrade's modifiers. Enhanced Processing's effect is now written in data/upgrades/upgrades.json as { target: max_compute, operation: percent, value: 10 }. Operations available: add, multiply, percent.",
      "A purchase is refused, changing nothing, if there isn't enough Data or the upgrade is already at its maximum level. A new game clears owned upgrades. The resource history records both changes with the reason \"Purchased Enhanced Processing\".",
      "Not used yet: research time, upkeep, prerequisites, exclusions and refunds."
    ],
    files: [
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (purchase, modifiers, owned levels)"
      ],
      [
        "scripts/simulation/upgrade_definition.gd",
        "edited (operation check)"
      ],
      [
        "scripts/simulation/player_state.gd",
        "edited (max_compute)"
      ],
      [
        "scripts/simulation/player_config.gd",
        "edited"
      ],
      [
        "config/player_config.tres",
        "edited"
      ],
      [
        "data/upgrades/upgrades.json",
        "edited"
      ],
      [
        "scripts/ui/upgrade_purchase_button.gd",
        "edited"
      ],
      [
        "scripts/ui/resource_bar_display.gd",
        "edited"
      ]
    ],
    tests: [
      "New test, 28 checks, all pass. A new game starts with Data 100, Compute 100 and max Compute 100, and the bar shows Compute \"100 / 100\".",
      "A real click on the AI Lab button bought it: Data 100 → 90, max Compute 100 → 110, current Compute stayed at 100, and the bar showed \"90\" and \"100 / 110\". The button changed to OWNED (disabled), and the history got exactly two entries: Data −10 and Max Compute +10, both \"Purchased Enhanced Processing\".",
      "Buying again was refused (max level 1). With 9.5 Data it was refused and nothing changed; with exactly 10 it succeeded. An unknown id was refused. A new game cleared ownership and made the button buyable again.",
      "Compute is now capped: setting it to 150 or restoring past the maximum stops at 100, it can reach 110 after the purchase, and lowering the maximum lowers Compute.",
      "The engine is generic: a test upgrade written only in data (add 5 max Compute, double Energy, max level 3) worked three times, then was refused. A modifier with an unknown operation is reported when the file loads.",
      "Older tests that assumed Compute had no limit, or that showed Compute without its maximum, were updated. All three permanent tests and the full regression pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5).",
      "The resource bar shows Compute 100 / 100. Click AI Lab, then Enhanced Processing: Data drops by 10, Compute shows 100 / 110 and the button reads OWNED.",
      "The Output panel shows \"Data −10 … Purchased Enhanced Processing\" and \"Max Compute +10 (100 → 110) Purchased Enhanced Processing\".",
      "Optional: with DEBUG Resources set Data to 5 first; clicking then does nothing."
    ]
  },
  {
    n: 68,
    date: "8 Dec 2026",
    title: "An upgrade can't be bought twice unless it has more levels",
    changed: [
      "No code changes: this rule was already added in Step 67, because without it a second click would have spent another 10 Data for another +10%.",
      "How it works: Upgrades.purchase() refuses an upgrade once its owned level reaches the Maximum level in the data file. With max_level 1 (Enhanced Processing) it can be bought once; with max_level 3 it can be bought three times, and each level applies its effects again.",
      "A refused purchase changes nothing: no Data spent, no history entry. The button shows the price until the last level is bought, then reads OWNED and is disabled. A new game resets owned levels."
    ],
    files: [],
    tests: [
      "New test, 9 checks, all pass. Five real clicks on Enhanced Processing bought it once: level 1, Data 90, max Compute 110, one purchase in the history. The button then read OWNED and was disabled.",
      "Buying it again through code was refused even with 1,000 Data, and nothing changed.",
      "The same upgrade with max_level 3: clicks 1–3 bought levels 1–3 (max Compute 110 → 121 → 133.1, Data 90 → 80 → 70), and click 4 did nothing. The button stayed buyable until level 3.",
      "A new game reset the level so it could be bought again. The full regression from Step 67 still applies (no code changed)."
    ],
    verify: [
      "Press Play (F5), click AI Lab, then click Enhanced Processing several times: Data drops by 10 only once and Compute shows 100 / 110.",
      "To see several levels: set \"max_level\": 3 in data/upgrades/upgrades.json and run again. It can then be bought three times before it reads OWNED."
    ],
    note: "The screen looks the same as Step 67."
  },
  {
    n: 69,
    date: "8 Dec 2026",
    title: "Second upgrade: Parallel Processing, requires Enhanced Processing",
    changed: [
      "A second upgrade was added to data/upgrades/upgrades.json, with no new code: Parallel Processing (Processing category, tier 2, cost 20 Data, +15% maximum Compute, max level 1). Its prerequisite is Enhanced Processing.",
      "The game now loads 2 upgrades. The loader already checks that a prerequisite names a real upgrade, so a misspelt prerequisite is reported in the Output panel.",
      "Not done yet, on purpose: the prerequisite isn't enforced when buying, and Parallel Processing has no button on the AI Lab screen. Cost 20 and +15% are placeholder values to adjust while balancing."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "edited"
      ]
    ],
    tests: [
      "New test, 8 checks, all pass. Both upgrades load in file order with no problems. Parallel Processing has the right name, category, cost, tier, +15% max Compute effect and max level, and it validates cleanly.",
      "Its prerequisite is enhanced_processing, which exists; tier 1 holds Enhanced Processing and tier 2 Parallel Processing. Enhanced Processing itself is unchanged.",
      "Misspelling the prerequisite (\"enhanced_procesing\") is reported when loading.",
      "Two older tests that expected exactly one upgrade were updated. All three permanent tests and the full regression pass; one test_speed timing check failed once under load and passed on both re-runs."
    ],
    verify: [
      "Press Play (F5): the Output panel says \"Upgrades: loaded 2 upgrade definition(s) from res://data/upgrades/upgrades.json\", with no problems listed.",
      "Open data/upgrades/upgrades.json to see the Parallel Processing entry and its \"prerequisites\": [\"enhanced_processing\"]."
    ],
    note: "The screen looks the same as Step 67."
  },
  {
    n: 70,
    date: "8 Dec 2026",
    title: "Parallel Processing stays unavailable until Enhanced Processing is bought",
    changed: [
      "An upgrade is now unavailable until every prerequisite listed in the data file is owned. Upgrades.purchase() refuses it, changing nothing, however much Data you have. The rule works the same for every upgrade and any number of prerequisites.",
      "The AI Lab screen has a second button, under Enhanced Processing, so you can see this: \"Parallel Processing   LOCKED\", disabled, with \"Requires: Enhanced Processing\" in its tooltip. As soon as Enhanced Processing is bought it changes to \"Parallel Processing   20 Data\" and can be bought (+15% maximum Compute: 110 → 126.5).",
      "A new game locks it again. Exclusions, research time, upkeep and refunds are still not used."
    ],
    files: [
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (is_available, get_missing_prerequisites)"
      ],
      [
        "scripts/ui/upgrade_purchase_button.gd",
        "edited (locked state)"
      ],
      [
        "scenes/main.tscn",
        "edited (ParallelProcessingButton)"
      ]
    ],
    tests: [
      "New test, 15 checks, all pass. In a new game, Parallel Processing is unavailable (missing: Enhanced Processing) and its button sits 16 px under Enhanced Processing, reading LOCKED, disabled, with \"Requires: Enhanced Processing\" in the tooltip.",
      "A real click on the locked button bought nothing (Data 100, max Compute 100, no history entry). Buying it through code was refused even with 1,000 Data.",
      "After a real click on Enhanced Processing (Data 90, max Compute 110), Parallel Processing became available, and its button changed at once to \"20 Data\", enabled. Clicking it bought it: Data 70, max Compute 126.5, and both buttons read OWNED.",
      "A new game locked it again. With two prerequisites, both were needed: owning one still left it locked, with the other named in the tooltip.",
      "All three permanent tests and the full regression pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5) and click AI Lab.",
      "Parallel Processing reads LOCKED; hover it to see \"Requires: Enhanced Processing\". Clicking it does nothing.",
      "Click Enhanced Processing: Parallel Processing changes to \"20 Data\". Click it: Data drops by 20 and Compute shows 100 / 126."
    ]
  },
  {
    n: 71,
    date: "8 Dec 2026",
    title: "Universal modifier manager combines active upgrade effects",
    changed: [
      "New global, Modifiers (scripts/simulation/modifier_manager.gd). It collects the modifiers of every owned upgrade and combines them for any target with one rule: (base + Σ add) × (1 + Σ percent ÷ 100) × Π multiply. Percentages from different upgrades add together, multipliers multiply, and an upgrade at level L counts L times.",
      "The result is always worked out from the base value, so it never compounds by accident and the order upgrades were bought in doesn't matter.",
      "Buying no longer changes stats directly. Upgrades.purchase() spends the Data and raises the level, then Modifiers recalculates. The player's resource limits (max Compute) are set to their starting value from config/player_config.tres combined with every active modifier. A new game or reloading the data file recalculates too.",
      "Change in numbers: with both upgrades, max Compute is now 125 (+10% and +15% combined into +25%) instead of 126.5 (one after the other). For the same reason three levels of +10% now give 130, not 133.1.",
      "Universal: any system can ask Modifiers.get_value(target, base) for its own number, e.g. a future upgrade on spread_per_hour. Only resource limits are applied for now; nothing else reads modifiers yet. Upgrades also no longer change spendable resources such as Energy or Data directly."
    ],
    files: [
      [
        "scripts/simulation/modifier_manager.gd",
        "new"
      ],
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (effects moved out, get_owned_ids)"
      ],
      [
        "project.godot",
        "edited (Modifiers global)"
      ]
    ],
    tests: [
      "New test, 21 checks, all pass. The combining rule: +10% → exactly 110; +10% and +15% → 125 in either order; add, then percent, then multiply ((100+20) × 1.5 × 2 = 360); ×2 ×3 = ×6; levels count 3 times; −20% reduces.",
      "Real clicks on both AI Lab buttons: one active modifier, then two, giving max Compute 110 then 125, with the bar showing \"100 / 125\". The history logged each purchase's Data and Max Compute change with its reason.",
      "Recalculating again changed nothing, with no compounding. Any target can be read, such as spread_per_hour, and combines the same way.",
      "A new game removed every effect (max Compute 100). A 3-level data-only upgrade combined to (100+15) × 1.3 = 149.5, and reloading the data file recalculated it.",
      "Phase 7 tests (upgrade definition, manager, purchase, prerequisites, buttons) pass, along with the Checkpoint 3 globals check and the three permanent tests. Three older tests were updated for the combined numbers (125, 130) and for Energy no longer being changed by upgrades. Full regression waits for the next checkpoint."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5) and click AI Lab.",
      "Buy Enhanced Processing (Compute 100 / 110), then Parallel Processing: Compute shows 100 / 125.",
      "The Output panel shows \"Max Compute +15 (110 → 125)  Purchased Parallel Processing\"."
    ]
  },
  {
    n: 72,
    date: "8 Dec 2026",
    title: "Positive and negative modifiers (bonuses and penalties)",
    changed: [
      "Every modifier operation now has defined rules for both directions, so an upgrade can give bonuses, penalties, or both: add (+20 / −20), percent (+10% / −10%), multiply (above 1 raises, 0–1 lowers, 0 zeroes).",
      "Bonuses and penalties on the same value combine (+15% and −5% make +10%). Penalties can't push a value below zero: the combined percent stops at −100%, and player stats are never negative. If a penalty lowers max Compute below your current Compute, Compute drops with it, and the history logs both changes.",
      "A negative multiplier would flip a value's sign, so it is refused in play and reported when the data file loads, with a hint to use 0–1 instead. Modifiers.is_penalty() tells bonuses from penalties.",
      "Upgrade buttons now list each effect with its sign in the tooltip, e.g. \"+10% Max Compute\", \"−5 Max Compute\", \"×0.8 Max Compute\".",
      "The two real upgrades are unchanged (both bonuses). Penalties were tested with test-only upgrades."
    ],
    files: [
      [
        "scripts/simulation/modifier_manager.gd",
        "edited"
      ],
      [
        "scripts/simulation/upgrade_definition.gd",
        "edited (negative multiplier check)"
      ],
      [
        "scripts/ui/upgrade_purchase_button.gd",
        "edited (effects in tooltip)"
      ]
    ],
    tests: [
      "New test, 23 checks, all pass. Rules: −20 → 80; −10% → 90; ×0.8 → 80; +15% −5% → 110; +20 −20 → 100; a mixed case = 99; −150% stops at 0; three levels of −5 → 85; bonuses and penalties are told apart correctly.",
      "A negative multiplier is refused and reported in the data; negative add, negative percent and ×0.5 validate cleanly.",
      "Bought through Upgrades.purchase(): a +30% bonus → max Compute 130, then a −20 / −10% penalty → 96. Compute dropped from 100 to 96, and the history logged \"Max Compute −34 (130 → 96)  Purchased Drag\". A −500 penalty left max Compute and Compute at 0, never negative. A new game removed the penalties.",
      "Tooltips read \"+10% Max Compute\", and \"+15% Max Compute\" then \"Requires: Enhanced Processing\" on the locked button. Costs still read \"10 Data\".",
      "Phase 7 tests and the three permanent tests pass. One older test was updated for the effect line now in the tooltip."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, press Play (F5), click AI Lab and hover the buttons: each lists its effect, e.g. \"+10% Max Compute\".",
      "To try a penalty: add { \"target\": \"max_compute\", \"operation\": \"add\", \"value\": -30 } to Parallel Processing's modifiers in data/upgrades/upgrades.json. Its tooltip shows \"−30 Max Compute\", and after buying both upgrades the maximum is (100 − 30) × 1.25 = 87.5, so Compute drops with it and shows 87 / 87 (rounded down). Undo the edit afterwards."
    ],
    note: "The screen looks the same as Step 71 (the new text is in tooltips)."
  },
  {
    n: 73,
    date: "8 Dec 2026",
    title: "Mutually exclusive upgrades",
    changed: [
      "The Exclusions property in the upgrade data now works. Once you own an upgrade, every upgrade it is mutually exclusive with becomes unavailable for the rest of the game: Upgrades.purchase() refuses it, however much Data you have.",
      "Exclusions work both ways, so a pair only needs to be listed once: if A lists B, owning A blocks B and owning B blocks A. An upgrade can exclude several others, and unrelated upgrades are unaffected.",
      "Buttons: an excluded upgrade reads \"<name>   EXCLUDED\", disabled, with \"Excluded by: <owned upgrade>\" in the tooltip. Upgrades with exclusions always show \"Can't be combined with: …\" in their tooltip, so you know before buying. If an upgrade is both excluded and missing a prerequisite, it shows EXCLUDED, since buying the prerequisite won't help.",
      "A new game makes everything available again. The two real upgrades have no exclusions, so the AI Lab screen looks unchanged; this was tested with test-only upgrades."
    ],
    files: [
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (get_blocking_exclusions, get_exclusive_with)"
      ],
      [
        "scripts/ui/upgrade_purchase_button.gd",
        "edited (excluded state)"
      ]
    ],
    tests: [
      "New test, 17 checks, all pass. Using test upgrades Stealth Routing (excludes Brute Force) and Brute Force: both start buyable, and each tooltip names the other.",
      "A real click bought Stealth Routing; Brute Force then read EXCLUDED, \"Excluded by: Stealth Routing\". A click on it bought nothing, and buying it through code was refused even with 1,000 Data. An unrelated upgrade could still be bought.",
      "The other direction: in a new game, buying Brute Force first blocked Stealth Routing, the one listing the exclusion.",
      "Excluded plus missing prerequisite shows EXCLUDED, and owning the prerequisite doesn't help. One upgrade excluding two others blocks only those pairs.",
      "Phase 7 tests and the three permanent tests pass."
    ],
    verify: [
      "In data/upgrades/upgrades.json, change Parallel Processing's \"prerequisites\" to [] and its \"exclusions\" to [\"enhanced_processing\"]. Then click Reload in the editor and press Play (F5).",
      "Click AI Lab and hover either button: \"Can't be combined with: …\". Buy one: the other reads EXCLUDED, with \"Excluded by: …\" in its tooltip.",
      "Undo the edit afterwards (prerequisites [\"enhanced_processing\"], exclusions [])."
    ]
  },
  {
    n: 74,
    date: "8 Dec 2026",
    title: "Upgrades with recurring resource upkeep",
    changed: [
      "The Upkeep property in the upgrade data now works. Every simulated hour, after the hourly income, each owned upgrade charges its upkeep (e.g. { \"energy\": 2 } per hour), times its level. Upkeep starts the hour after buying.",
      "Data, Compute, Energy and AI Integrity are reduced by upkeep. Exposure is a cost that rises instead (+0.5% per hour, say).",
      "Amounts from all upgrades are added together and logged as one history entry per resource, reason \"Upgrade upkeep\".",
      "If there isn't enough, the resource stops at 0, or Exposure at 100%. Nothing else happens yet: unpaid upkeep doesn't switch upgrades off.",
      "Driven only by the simulation tick, so pausing stops it and 1×, 2× and 4× give identical results. A new game clears it.",
      "Upgrade tooltips show \"Upkeep per hour: 2 Energy, 0.5% Exposure\". The two real upgrades have no upkeep, so nothing changes in normal play until upgrades with upkeep are added to the data file."
    ],
    files: [
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (get_total_upkeep, charge_upkeep on sim_tick)"
      ],
      [
        "scripts/ui/upgrade_purchase_button.gd",
        "edited (upkeep in tooltip)"
      ]
    ],
    tests: [
      "New test, 17 checks, all pass. Using test upgrades Server Rig (2 Energy + 0.5% Exposure per hour, up to level 3) and Cache (1 Energy + 3 Compute): totals add up across upgrades and double at level 2, and buying doesn't charge immediately.",
      "After 1 hour: Energy −5, Compute −3, Exposure +1%, Data only got its income. The history showed the income, then one \"Upgrade upkeep\" entry each for Compute, Energy and Exposure.",
      "Paused for 100 real seconds: nothing was charged. After 11 hours: Energy 45, Compute 67, Exposure 11%. Running on, Energy stopped at 0 and Exposure at 100%, never beyond.",
      "24 hours at 1× and at 4×, fed uneven frame times, gave identical resources (Energy 0, Compute 28, Exposure 24%). A new game charged nothing.",
      "Tooltip text is correct, and the real upgrades have no upkeep line. Phase 7 tests and the three permanent tests pass."
    ],
    verify: [
      "In data/upgrades/upgrades.json, set Enhanced Processing's \"upkeep\" to { \"energy\": 2 }. Then click Reload in the editor and press Play (F5).",
      "Click AI Lab and hover Enhanced Processing: \"Upkeep per hour: 2 Energy\". Pick a starting country, then buy it: Energy drops by 2 every simulated hour, and the Output panel shows \"Energy −2 … Upgrade upkeep\". Pausing stops it.",
      "Undo the edit afterwards (\"upkeep\": {})."
    ]
  },
  {
    n: 75,
    date: "8 Dec 2026",
    title: "Upgrades that take simulated time to research",
    changed: [
      "The Research time property in the upgrade data now works. An upgrade with research_time 0 still takes effect at once.",
      "An upgrade with research_time above 0 starts researching when bought: its Data is spent immediately, then it counts down one simulated hour per tick. Fractions round up, so 2.5 → 3 hours. At 0 it gains its level and its effects apply, logged as \"Researched <name>\".",
      "While researching it can't be bought again. It doesn't count as owned yet for prerequisites, upkeep or effects, but it already blocks upgrades it is mutually exclusive with, so you can't start both.",
      "Several upgrades can research at the same time. Pausing stops the countdown, every speed gives the same result, and a new game cancels research in progress.",
      "Buttons show \"<name>   RESEARCHING  6h\", disabled, counting down every simulated hour. The tooltip shows \"Research time: 6 hours\".",
      "Under the hood, Upgrades has new research_started, research_progressed, research_completed and level_gained signals. Modifiers now recalculates on level_gained, so effects arrive when research finishes. The two real upgrades still have research time 0, so normal play is unchanged."
    ],
    files: [
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (research countdown)"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (listens to level_gained)"
      ],
      [
        "scripts/ui/upgrade_purchase_button.gd",
        "edited (researching state)"
      ]
    ],
    tests: [
      "New test, 26 checks, all pass. Using a test upgrade Deep Learning (6 hours, +20% max Compute, 1 Energy upkeep): a real click spent the Data at once (100 → 90), but it stayed level 0 with no effect, and the button read \"RESEARCHING  6h\".",
      "While researching: it couldn't be bought again, its dependent upgrade stayed LOCKED, and an exclusive rival was already blocked.",
      "Paused for 50 real seconds: no progress. After 1 hour the button read 5h. At 6 hours it finished: level 1, max Compute 120, history \"Researched Deep Learning\", and its dependent upgrade unlocked. Upkeep started the hour after.",
      "Two researches at once (6h and 2.5h → 3h) finished at hours 3 and 6, combining to 126. A new game cancelled research, and nothing completed later.",
      "12 hours at 1× and at 4×, with uneven frame times, gave identical completion hours and resources. The real upgrades still apply at once. Phase 7 tests and the three permanent tests pass."
    ],
    verify: [
      "In data/upgrades/upgrades.json, set Enhanced Processing's \"research_time\" to 6. Then click Reload in the editor and press Play (F5).",
      "Pick a starting country, click AI Lab and buy Enhanced Processing. Data drops by 10 at once, and the button reads \"RESEARCHING  6h\", counting down each simulated hour; Parallel Processing stays LOCKED.",
      "After 6 hours Compute shows 100 / 110, the button reads OWNED and Parallel Processing unlocks. Undo the edit afterwards (\"research_time\": 0)."
    ]
  },
  {
    n: 76,
    date: "8 Dec 2026",
    title: "Devolve button: remove an upgrade and get 50% of its cost back",
    changed: [
      "Each upgrade on the AI Lab screen now has a Devolve button to its right, showing the refund: \"Devolve   +5 Data\" for Enhanced Processing, \"+10 Data\" for Parallel Processing.",
      "Devolving removes one level of the upgrade and returns 50% of its cost in Data. Its effects and upkeep go with it, and anything it excluded becomes available again.",
      "The refund share is a setting (Refund Percent in config/upgrade_config.tres). An upgrade with a refund_value above 0 in the data returns that amount instead. The history logs both changes as \"Devolved <name>\".",
      "The button is enabled only when devolving is allowed, and its tooltip explains why not otherwise. It's refused if the upgrade isn't owned, if research is still in progress, or if another owned or researching upgrade needs it as a prerequisite. So with both upgrades owned, Enhanced Processing reads \"Needed by: Parallel Processing\" until that one is devolved first.",
      "Upgrades has new devolve(), can_devolve(), get_refund(), get_dependents() and a level_lost signal; Modifiers recalculates on it."
    ],
    files: [
      [
        "scripts/ui/upgrade_devolve_button.gd",
        "new"
      ],
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (devolve)"
      ],
      [
        "scripts/simulation/upgrade_config.gd",
        "edited (refund_percent)"
      ],
      [
        "config/upgrade_config.tres",
        "edited"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (listens to level_lost)"
      ],
      [
        "scripts/simulation/upgrade_definition.gd",
        "edited (refund_value doc)"
      ],
      [
        "scripts/ui/upgrade_purchase_button.gd",
        "edited"
      ],
      [
        "scenes/main.tscn",
        "edited (two Devolve buttons)"
      ]
    ],
    tests: [
      "New test, 22 checks, all pass. The Devolve buttons sit 16 px right of each upgrade on the same row. Before buying they are disabled (\"Enhanced Processing isn't owned.\"), and clicking does nothing.",
      "After buying both (Data 70, max Compute 125), Enhanced Processing's Devolve was disabled with \"Needed by: Parallel Processing\" and refused through code.",
      "A real click on Parallel Processing's Devolve gave +10 Data and max Compute 110; the history logged \"Devolved Parallel Processing\" for both. Then devolving Enhanced Processing gave +5 and max Compute 100, and Parallel Processing read LOCKED again. Net: paid 30, got 15 back.",
      "With test data: devolving a level-3 upgrade removed one level (max Compute 130 → 120, Compute dropped with it, +3.5 Data, upkeep 3 → 2 per hour). A researching dependent also blocked the last level. Research in progress couldn't be devolved. refund_value 30 overrode the 50%. Devolving freed an excluded upgrade.",
      "Phase 7 tests and the three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, press Play (F5) and click AI Lab: each upgrade has a Devolve button, disabled until owned.",
      "Buy both upgrades (Data 70, Compute 100 / 125). Hover Enhanced Processing's Devolve: \"Needed by: Parallel Processing\".",
      "Click Parallel Processing's Devolve: Data 80, Compute 100 / 110. Then Enhanced Processing's: Data 85, Compute 100 / 100."
    ]
  },
  {
    n: 77,
    date: "8 Dec 2026",
    title: "No devolving an upgrade that another purchased upgrade depends on",
    changed: [
      "No code changes: this rule was already added in Step 76, because a devolve button without it would leave upgrades owned without their prerequisites.",
      "How it works: Upgrades.can_devolve() refuses the last level of an upgrade while any owned or researching upgrade lists it as a prerequisite (get_dependents). Its Devolve button is disabled with \"Needed by: <names> (devolve that first)\".",
      "Devolving the dependents first, from the end of a chain inward, frees it. Extra levels of a multi-level prerequisite can still be devolved; only its last level is protected."
    ],
    files: [],
    tests: [
      "New test, 12 checks, all pass. With both real upgrades owned, Enhanced Processing's Devolve was disabled with \"Needed by: Parallel Processing\". Three real clicks and a direct call changed nothing (Data 70, max Compute 125).",
      "After devolving Parallel Processing, Enhanced Processing's button enabled and devolved it (Data 85, max Compute 100).",
      "Test chain A ← B ← C plus A ← D: only C and D could be devolved at first. A stayed protected until both B and D were gone.",
      "A level-2 prerequisite could drop to level 1 while its dependent was owned, but not to 0. No code changed, so the Step 76 Phase 7 run still applies."
    ],
    verify: [
      "Press Play (F5), click AI Lab and buy both upgrades. Enhanced Processing's Devolve is disabled; hover it for \"Needed by: Parallel Processing\".",
      "Devolve Parallel Processing first: Enhanced Processing's Devolve becomes clickable."
    ],
    note: "The screen looks the same as Step 76."
  },
  {
    n: 78,
    date: "8 Dec 2026",
    title: "Tooltips with an upgrade's exact numerical effects and requirements",
    changed: [
      "Upgrade tooltips are rebuilt into clear sections: the name, the description, the level for multi-level upgrades (\"Level 1 / 3\"), then EFFECTS and REQUIREMENTS. A last line shows its state: \"Missing: …\", \"Excluded by: …\" or \"Researching: 4 hours left\".",
      "EFFECTS lists each modifier with its sign (+10% Max Compute, −20 Max Compute, ×1.25 Spread Per Hour), marked \"(active)\" once owned.",
      "For stats the game applies, EFFECTS also shows the exact result of buying, worked out by the real combining rule from everything you already own: e.g. Parallel Processing reads \"Max Compute: 100 → 115\" on its own, and \"110 → 125\" once Enhanced Processing is owned.",
      "REQUIREMENTS shows the cost against your Data (\"Cost: 20 Data (you have 12) — not enough\"), every prerequisite marked (owned) or (not owned), upgrades it can't be combined with, research time and upkeep per hour.",
      "The tooltip is rebuilt each time it appears, so the numbers are always current. Every line's wording is an editable setting on the button (Tooltip group). Modifiers gained get_base() and preview() to calculate a result without changing anything."
    ],
    files: [
      [
        "scripts/ui/upgrade_purchase_button.gd",
        "edited (build_tooltip)"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (get_base, preview)"
      ]
    ],
    tests: [
      "New test, 11 checks, all pass. preview() gives 100 → 110 for +10% Max Compute, and nothing for stats it doesn't apply yet.",
      "The exact tooltips of both real upgrades, line by line: Enhanced Processing \"Max Compute: 100 → 110\", \"Cost: 10 Data (you have 100)\". Parallel Processing \"100 → 115\", \"Requires: Enhanced Processing (not owned)\", \"Missing: Enhanced Processing\".",
      "After a real click buying Enhanced Processing: its effect reads (active) with no preview, and Parallel Processing shows the combined \"110 → 125\" and \"(owned)\". With Data set to 12.7, the same tooltip read \"(you have 12) — not enough\", showing it's rebuilt on display.",
      "A test upgrade with a penalty, a multiplier, 3 levels, research time, upkeep and an exclusion produced the full expected tooltip, the researching countdown, \"Excluded by\" on its rival, and an exact next-level preview. A real hover showed the tooltip on screen.",
      "Phase 7 tests and the three permanent tests pass. Five older tests were updated for the new tooltip layout."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, press Play (F5) and click AI Lab.",
      "Hover Enhanced Processing: EFFECTS \"+10% Max Compute\", \"Max Compute: 100 → 110\"; REQUIREMENTS \"Cost: 10 Data (you have 100)\".",
      "Hover Parallel Processing: \"Requires: Enhanced Processing (not owned)\". Buy Enhanced Processing and hover it again: \"Max Compute: 110 → 125\" and \"(owned)\"."
    ]
  },
  {
    n: 79,
    date: "8 Dec 2026",
    title: "Hexagonal research nodes replace the temporary upgrade buttons",
    changed: [
      "The four temporary buttons on the AI Lab screen (two purchase, two devolve) are gone. In their place is a research tree with one clickable hexagonal research node per upgrade.",
      "Nodes are created from the upgrade data, not placed by hand: adding an entry to data/upgrades/upgrades.json adds a node, and reloading the data rebuilds the tree.",
      "Each node shows the upgrade's name (wrapped to fit) and its state, styled per state: available (green outline, cost in Data, in red if you can't afford it), OWNED (green fill), RESEARCHING 5h (amber, counting down), LOCKED (grey), EXCLUDED (dim red). Hovering an available node lightens it.",
      "Left-click buys the upgrade; right-click devolves one owned level (this replaces the Devolve buttons). Only clicks inside the hexagon count, not the empty corners of its box.",
      "The tooltip from Step 78 is unchanged, plus a last line \"Right-click: devolve one level (+5 Data)\" or \"Can't devolve: needed by …\".",
      "Layout for now is a simple honeycomb row from the top-left; arranging by tier, category or prerequisites is left for later. Size and colours are settings (research_tree.gd: Node Radius, Gap; research_node.gd: Hexagon group)."
    ],
    files: [
      [
        "scripts/ui/research_node.gd",
        "new"
      ],
      [
        "scripts/ui/research_tree.gd",
        "new"
      ],
      [
        "scenes/main.tscn",
        "edited (ResearchTree replaces the 4 buttons)"
      ],
      [
        "scripts/ui/upgrade_purchase_button.gd",
        "removed"
      ],
      [
        "scripts/ui/upgrade_devolve_button.gd",
        "removed"
      ]
    ],
    tests: [
      "New test, 22 checks, all pass. The old buttons are gone, and the tree has one node per upgrade (enhanced_processing, parallel_processing), 156 × 135 px in a honeycomb. Their states read \"10 Data\" and LOCKED, with the green outline and dark fill drawn on screen.",
      "Hit test: the centre is inside, the box corner outside; a real click in the empty corner bought nothing. A real left-click inside bought Enhanced Processing (Data 90, max Compute 110, OWNED), which unlocked Parallel Processing (\"20 Data\"). Buying that gave max Compute 125 and the owned fill.",
      "Right-click on Enhanced Processing while it was needed did nothing. Right-click devolved Parallel Processing (+10, max Compute 110), then Enhanced Processing (+5, Parallel Processing LOCKED again). With 5 Data a left-click bought nothing.",
      "Reloading test data rebuilt the tree with 4 nodes, showing RESEARCHING 3h, EXCLUDED and a long name wrapped over 3 lines (screenshot). Back to the real data: 2 nodes.",
      "All Phase 7 tests pass after moving them from the old buttons to the nodes (13 tests updated; devolving now by right-click). The three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5) and click AI Lab: two hexagons, Enhanced Processing (10 Data) and Parallel Processing (LOCKED).",
      "Left-click Enhanced Processing: it turns OWNED (green fill) and Parallel Processing unlocks. Left-click that too: Compute 100 / 125.",
      "Right-click Parallel Processing: it devolves (+10 Data). Then right-click Enhanced Processing (+5 Data). Hover any node for its full tooltip."
    ],
    note: "Second screenshot (shots/step79b.png): node states with test data: researching, excluded, available, wrapped long name."
  },
  {
    n: 80,
    date: "8 Dec 2026",
    title: "Connection lines between research nodes and their prerequisites",
    changed: [
      "The research tree now draws a line from each node to each of its prerequisites, read from the upgrade data. On the AI Lab screen that is one line, Enhanced Processing to Parallel Processing.",
      "Lines run from the edge of one hexagon to the edge of the other, never across a node, and are drawn behind the nodes. They're grey while the prerequisite isn't owned and turn green once it is.",
      "Lines update straight away when an upgrade is bought, finishes research or is devolved, and when a new game starts. A prerequisite naming an upgrade that doesn't exist is skipped.",
      "The gap between nodes went from 8 to 40 px so the lines are visible. Line width and both colours are settings (research_tree.gd, Connections group)."
    ],
    files: [
      [
        "scripts/ui/research_tree.gd",
        "edited (connection lines, gap 40)"
      ]
    ],
    tests: [
      "New test, 14 checks, all pass. With the real data there is one connection, Enhanced Processing → Parallel Processing, unmet. Its ends lie exactly on the two hexagon outlines and it's over 30 px long. The pixel midway is grey on screen.",
      "A real click buying Enhanced Processing made it met, and the pixel turned green. Right-click devolving turned it grey again, as did a new game. Node centres stay node-coloured, so lines never cross a node.",
      "Test data: C needs A and B, D needs C and a non-existent 'ghost'. That gave exactly three lines (ghost skipped), each with both ends on the outlines. Owning A and B turned their lines green while C → D stayed grey (second screenshot).",
      "Phase 7 tests and the three permanent tests pass. Two layout checks were updated for the wider gap."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5) and click AI Lab: a grey line joins Enhanced Processing and Parallel Processing.",
      "Left-click Enhanced Processing: the line turns green. Right-click it to devolve: the line turns grey again."
    ],
    note: "Second screenshot (shots/step80b.png): a test tree where C needs A and B (both owned, green lines) and D needs C (grey)."
  },
  {
    n: 81,
    date: "8 Dec 2026",
    title: "Node colours: purchased green, available amber, locked grey",
    changed: [
      "Research nodes are now coloured by state: purchased nodes green (outline, status and a green fill), available nodes amber (outline and cost), locked nodes grey (as before).",
      "Researching used to be amber, which now means available, so researching nodes are blue. Excluded nodes stay dim red. If you can't afford an available node, its cost still shows in red.",
      "All colours are settings on research_node.gd (Hexagon group): Available Color, Owned Color, Owned Fill Color, Locked Color, Researching Color, Excluded Color. The connection lines from Step 80 keep their colours (green once met, grey until then)."
    ],
    files: [
      [
        "scripts/ui/research_node.gd",
        "edited (state colours)"
      ]
    ],
    tests: [
      "New test, 6 checks, all pass, reading the actual screen colours of each node's outline after real clicks.",
      "New game: Enhanced Processing amber, Parallel Processing grey. After buying Enhanced Processing: it is green with a green fill, and Parallel Processing amber. After buying both: both green. New game: back to amber and grey.",
      "A researching test upgrade shows blue, distinct from an amber available one.",
      "Phase 7 tests and the three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5) and click AI Lab: Enhanced Processing amber, Parallel Processing grey.",
      "Left-click Enhanced Processing: it turns green and Parallel Processing turns amber. Buy that too: both green."
    ]
  },
  {
    n: 82,
    date: "8 Dec 2026",
    title: "Upgrade details in the right-hand panel when a node is selected",
    changed: [
      "Your choice for this step: a left-click on a research node now selects it instead of buying it. Any node can be selected, even locked or excluded ones. The selected node gets a white inner ring.",
      "On the AI Lab screen the right-hand panel shows the selected upgrade: its name, category and tier, then the same details as its tooltip (description, level, effects with exact results, requirements, state). The details stay live, so Data changes and the countdown update as you watch. With nothing selected it reads \"No upgrade selected\".",
      "Buying and devolving are now buttons at the bottom of the panel. Buy reads \"Buy   10 Data\" (or \"Research   12.5 Data · 6h\" for upgrades with research time) and is enabled only when the upgrade is available and affordable; once owned it reads \"Owned\". Devolve reads \"Devolve   +5 Data\" and is enabled only when allowed, with a tooltip saying why not (\"Not owned.\", \"Needed by …; devolve that first.\", \"Still researching.\").",
      "Right-click devolve on the nodes is removed, along with the devolve lines in node tooltips. On the World screen the right-hand panel still shows the selected country as before.",
      "The selection survives buying and a new game, and is cleared if the data is reloaded without that upgrade."
    ],
    files: [
      [
        "scripts/ui/upgrade_details_panel.gd",
        "new"
      ],
      [
        "scripts/ui/research_node.gd",
        "edited (click selects, selection ring)"
      ],
      [
        "scripts/ui/research_tree.gd",
        "edited (selection)"
      ],
      [
        "scenes/main.tscn",
        "edited (UpgradeDetails in InfoPanel)"
      ]
    ],
    tests: [
      "New test, 23 checks, all pass, all with real clicks. On the World screen the details panel is hidden; on AI Lab it exactly covers the right-hand panel and reads \"No upgrade selected\" with no buttons.",
      "Clicking Enhanced Processing selected it and bought nothing. The panel showed its title, \"Processing · Tier 1\", the exact effect (100 → 110) and cost, with Buy \"10 Data\" enabled and Devolve disabled (\"Not owned.\").",
      "Buy bought it (Data 90, max Compute 110); the panel switched to Owned with Devolve enabled. Selecting Parallel Processing moved the ring and showed 110 → 125 and \"(owned)\", and Buy bought it.",
      "Devolve on Enhanced Processing was disabled (\"Needed by Parallel Processing\") and clicking did nothing. Devolving Parallel Processing gave +10 Data. Right-click no longer devolves.",
      "Locked node: selectable, Buy disabled, \"Missing: Enhanced Processing\". With 4 Data, Buy was disabled and the panel said not enough; it re-enabled live when Data came back. Reloading data cleared the selection. A research upgrade showed \"Research 12.5 Data · 6h\", then \"Still researching.\".",
      "All Phase 7 tests pass after moving their buy and devolve clicks to the panel buttons (14 tests updated). The three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5) and click AI Lab: the right-hand panel reads \"No upgrade selected\".",
      "Click Enhanced Processing: it gets a white ring and the panel shows its details. Click Buy: Data 90, Compute 100 / 110.",
      "Click Parallel Processing and Buy it. Then click Enhanced Processing: Devolve is greyed out; hover it for the reason. Switch back to World: the panel shows countries again."
    ]
  },
  {
    n: 83,
    date: "8 Dec 2026",
    title: "Zooming and panning in the research tree",
    changed: [
      "The research tree now works like the world map. The mouse wheel zooms in and out toward the pointer, also while the pointer is over a node, between 0.4× and 2×, ×1.15 per notch.",
      "Click-and-drag on empty space pans the tree. A press only becomes a drag after 4 px of movement, and a drag never selects anything. Clicking nodes and the panel's Buy and Devolve still work at any zoom.",
      "Panning stops with at least 80 px of the tree still on screen, so it can't be lost. The tree clips at its edge, and connection lines zoom and pan with the nodes.",
      "Internally the nodes and lines now sit on a Canvas inside the tree, which is scaled and moved. Zoom limits, step, drag threshold and pan margin are settings (research_tree.gd, Zoom and pan group). reset_view() returns to 1× at the top-left; there is no button for it yet.",
      "Display only: zooming and panning never touch the simulation. Text scales with the canvas, so it looks slightly soft when zoomed in."
    ],
    files: [
      [
        "scripts/ui/research_tree.gd",
        "edited (canvas, zoom, pan)"
      ]
    ],
    tests: [
      "New test, 17 checks, all pass, using real mouse wheel and drag events. It starts at zoom 1 with no pan and clipped. One wheel notch over a node zoomed ×1.15 with the point under the pointer staying put, and the node grew ×1.15 on screen.",
      "The wheel stopped at 2× and at 0.4×. Dragging empty space panned by exactly the mouse movement (150, 90), the nodes moved with it, and nothing was selected. A 2 px wiggle didn't pan. A huge drag stopped with 80 px of the tree on screen.",
      "Zoomed ×1.75 and panned, a real click selected Parallel Processing and the panel's Buy bought Enhanced Processing (Data 90). A box corner outside the hexagon still isn't the node. The connection line is green on screen at its zoomed position. Resources are unaffected by zoom and pan.",
      "All Phase 7 tests pass (13 updated for the nodes' new place under the canvas). The three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5) and click AI Lab.",
      "Scroll the mouse wheel over the tree: it zooms toward the pointer. Drag on empty space: the tree moves; try to drag it off screen and it stops with part still visible.",
      "While zoomed, click a node and use Buy in the right-hand panel: it works as normal."
    ]
  },
  {
    n: 84,
    date: "8 Dec 2026",
    title: "Category tabs that switch between separate research trees",
    changed: [
      "The AI Lab now has a row of tabs above the research tree, one per upgrade category in the data, in order of first appearance. Clicking a tab shows only that category's upgrades as its own tree.",
      "Each category tree remembers its own zoom and pan while you switch tabs.",
      "Tabs come from the data: giving an upgrade a new \"category\" in data/upgrades/upgrades.json adds a tab. Both real upgrades are \"Processing\", so for now there is one tab; this was tested with test data in three categories.",
      "A prerequisite in another category gets no connection line, because it isn't in that tree. The node's tooltip and the right-hand panel still list it, showing (owned) or (not owned).",
      "Switching to a tab that doesn't contain the selected upgrade clears the selection. If the data is reloaded without the current tab's category, the first tab is shown. The tree moved down 40 px to make room for the tabs."
    ],
    files: [
      [
        "scripts/ui/research_category_tabs.gd",
        "new"
      ],
      [
        "scripts/ui/research_tree.gd",
        "edited (set_category, view per category)"
      ],
      [
        "scenes/main.tscn",
        "edited (CategoryTabs above ResearchTree)"
      ]
    ],
    tests: [
      "New test, 15 checks, all pass. With the real data there is one tab, Processing, showing both upgrades, with the tabs sitting above the tree.",
      "Test data with three categories gave three tabs (Processing, Stealth, Network) in order of first appearance. Processing stayed selected, showing only its own nodes and line.",
      "Real clicks on the tabs: Stealth showed only Stealth One and Two. Their cross-category prerequisite Proc One got no line but was still listed in the tooltip. Network showed its single node.",
      "Stealth zoomed to 1.5× and panned. Processing kept zoom 1, and returning to Stealth restored its view. Selecting Stealth One then switching to Processing cleared the selection and the panel. Buying Proc One in Processing showed it (owned) in Stealth Two's tooltip. Reloading the real data fell back to the Processing tab.",
      "Phase 7 tests and the three permanent tests pass. Two tests were updated for the tree's new position under the tabs."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5) and click AI Lab: one tab, Processing, above the tree.",
      "To see several tabs: in data/upgrades/upgrades.json change Parallel Processing's \"category\" to \"Network\" and run again. Two tabs appear; Processing shows Enhanced Processing, Network shows Parallel Processing. Undo the edit afterwards."
    ]
  },
  {
    n: "C7",
    date: "8 Dec 2026",
    title: "A new upgrade is just a new entry in the data file",
    changed: [
      "This checkpoint verifies Phase 7 as a whole. One small fix: the research node script still defaulted its upgrade id to \"enhanced_processing\", left over from the old button. It now defaults to empty; the tree always sets it.",
      "After that, a search of every script, scene and config found no code naming any specific upgrade; only comments mention them as examples. Everything about an upgrade comes from data/upgrades/upgrades.json.",
      "Proof: two brand-new upgrades were added only to the data file, and the game was started fresh. Botnet Relay is a new Network category, needs Enhanced Processing, takes 4 hours to research, costs 1 Energy/h and gives +20 Max Compute. Quantum Cache needs Botnet Relay, excludes Parallel Processing, has 2 levels, gives +20% and refunds a fixed 20. Both worked end to end with no code changes. The data file was then restored."
    ],
    files: [
      [
        "scripts/ui/research_node.gd",
        "edited (default upgrade id now empty)"
      ]
    ],
    tests: [
      "Checkpoint test, 19 checks, all pass. At game start all 4 upgrades loaded with no problems, and the new category appeared as a Network tab holding both new nodes joined by a line. Both started locked, Botnet Relay because its prerequisite is in the other tab.",
      "The panel showed the new data (\"Network · Tier 1\", \"Research 15 Data · 4h\", requirements, research time, upkeep). After buying Enhanced Processing in the Processing tab, Botnet Relay turned available with the exact preview 110 → 132.",
      "Buying it started research (Data 75, no effect yet). 4 simulated hours later it was owned with max Compute 132, and its upkeep then took 1 Energy per hour.",
      "Quantum Cache: level 1 gave 156 and excluded Parallel Processing. Level 2 gave 180 and read \"Owned\". Devolving twice refunded the fixed 20 each time and freed Parallel Processing. All done with real clicks on tabs, nodes and panel buttons.",
      "Full regression (every scratch test plus the three permanent tests): all pass. One older Checkpoint 3 check was updated: it only allowed interface scripts and the Player to listen to the hourly tick, and since Steps 74–75 the upgrade manager listens too, for upkeep and research."
    ],
    verify: [
      "Open data/upgrades/upgrades.json and copy the Parallel Processing entry. Give the copy a new \"id\" (e.g. \"test_node\"), a new \"name\" and a new \"category\" (e.g. \"Stealth\"), change \"prerequisites\" to [] and adjust cost or modifiers.",
      "Save, click Reload in the editor, press Play (F5) and click AI Lab. A Stealth tab appears with your new node; select it and Buy it. No code was touched.",
      "Delete the copy afterwards."
    ],
    note: "Phase 7 complete."
  },
  {
    n: "85–91",
    date: "8 Dec 2026",
    title: "Tree A: AI Processing and Evolution (7 upgrades)",
    changed: [
      "Phase 8 begins. The AI Lab's first real research tree, Tree A: AI Processing and Evolution, with the 7 upgrades from your table at your prices: Neural Expansion (8), Cognitive Compression (12), Parallel Thought (16), Autonomous Learning (20), Quantum Fabrication (28), Recursive Intelligence (35), Synthetic Consciousness (45). Every value is editable in data/upgrades/upgrades.json.",
      "Branching layout, as chosen. Neural Expansion opens three branches: Cognitive Compression, Parallel Thought and Autonomous Learning. Autonomous Learning leads to Quantum Fabrication. Recursive Intelligence needs Cognitive Compression and Parallel Thought. Synthetic Consciousness needs Recursive Intelligence and Quantum Fabrication. All listed prerequisites must be owned; lines connect them, and locked tooltips list what's missing.",
      "Effects that work now: Max Compute (+20%, +35%); Research time −15% (shorter research for upgrades that have it); Passive Data generation +20% (both hourly Data incomes); Energy upkeep +15% (any Energy upkeep); AI growth +25% (influence growth and spread).",
      "Positive AI upgrade effects +10% makes every beneficial effect of other upgrades 10% stronger, but not drawbacks: with everything owned max Compute is 100 × (1 + 22% + 38.5%) = 160.5.",
      "Your choice for effects whose systems don't exist yet: Ability upkeep −10%, Integrity decay +10% (a placeholder value, since the table gave none) and Government awareness growth +10% are stored and shown with \"(not active yet)\", and switch on when those systems are built.",
      "New generic effect targets, none written for a specific upgrade: passive_data, research_time, ai_growth, upkeep_<resource> and positive_effects. Their display names, which ones are drawbacks when they rise, and which are inactive are settings in config/modifier_config.tres.",
      "Placeholders removed (new permanent rule): the Phase 7 test upgrades Enhanced Processing and Parallel Processing, comments naming them, and the old \"AI Lab\" placeholder label. Reloading the data now also drops owned levels and research for upgrades that no longer exist, so nothing is left orphaned.",
      "Fixed: nodes removed by a data reload could still react to upgrade signals for one frame and print engine errors; they now ignore them."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "edited (7 official upgrades; test upgrades removed)"
      ],
      [
        "scripts/simulation/modifier_config.gd",
        "new"
      ],
      [
        "config/modifier_config.tres",
        "new"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (positive-effects boost, labels, inactive targets)"
      ],
      [
        "scripts/simulation/upgrade_manager.gd",
        "edited (research-time and upkeep effects, orphan clean-up)"
      ],
      [
        "scripts/simulation/player.gd",
        "edited (passive Data and AI growth effects)"
      ],
      [
        "scripts/simulation/influence_spread.gd",
        "edited (growth multiplier)"
      ],
      [
        "scripts/ui/research_node.gd",
        "edited (effect names, not-active marker, research hours, removed-node guard)"
      ],
      [
        "scripts/ui/upgrade_details_panel.gd",
        "edited (research hours)"
      ],
      [
        "scripts/simulation/player_config.gd",
        "edited (comment)"
      ],
      [
        "scenes/main.tscn",
        "edited (AI Lab placeholder removed)"
      ]
    ],
    tests: [
      "New test, 47 checks, all pass, with no engine errors. The data holds exactly the 7 upgrades with the table's names and costs and the branching prerequisites, and the test upgrades are gone. One tab, AI Processing and Evolution, shows 7 nodes and 8 lines matching the prerequisites. Neural Expansion starts available (\"8 Data\") and the rest locked. Every node's effects read as in the table, inactive ones marked. Locked tooltips list each missing prerequisite.",
      "Bought all 7 with real clicks on the nodes and the panel's Buy, checking each in turn:",
      "Neural Expansion −8 Data, max Compute 120, three branches open. Cognitive Compression stores Ability upkeep ×0.9; Recursive Intelligence stayed locked until Parallel Thought was owned too. Parallel Thought sets research ×0.85. Autonomous Learning makes an hour's income 1.2 instead of 1. Quantum Fabrication gives max Compute 155 and Energy upkeep ×1.15.",
      "Recursive Intelligence: max Compute 160.5, passive Data ×1.22 and research ×0.835, while Energy upkeep stays ×1.15. Synthetic Consciousness: AI growth ×1.275, and a starting country grew exactly 1.275× its normal hourly amount.",
      "Devolved all 7 newest-first through the panel (Neural Expansion refused while its branches were owned). Refunds were exactly 50% of each cost (22.5, 17.5, 14, 10, 8, 6, 4), every effect was gone (max Compute 100), and all nodes were back to their start states.",
      "With a test-only probe upgrade: Parallel Thought cut its 10 h research to 9 h (and it completed at 9 h), and Quantum Fabrication raised its 2 Energy/h upkeep to 2.3. Reloading a data file without these upgrades while they were owned dropped them and their effects (no orphans).",
      "Phase 7 tests now run on a saved copy of the old test data (23 tests, all pass), and the Checkpoint 7 test still passes. Income, growth, spread, determinism and Checkpoint 5 tests pass, as do the three permanent tests."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5) and click AI Lab: one tab, AI Processing and Evolution, with 7 nodes; only Neural Expansion is available (amber).",
      "Hover any node to read its effects. Locked ones say what's missing; inactive effects say \"(not active yet)\".",
      "Use DEBUG Resources to give yourself Data, then select and Buy upgrades along a branch and watch Compute (e.g. 100 / 120 after Neural Expansion). Select an owned upgrade and Devolve it: half its cost comes back.",
      "Balance values: edit costs and percentages in data/upgrades/upgrades.json; effect names in config/modifier_config.tres."
    ],
    note: "Screenshots: shots/step85_91_all.png (all 7 bought) and shots/step85_91_start.png (start of a game), both in the old honeycomb layout, replaced by the next entry."
  },
  {
    n: "91a",
    date: "8 Dec 2026",
    title: "Research trees laid out by tier",
    changed: [
      "Every research tree is now laid out vertically by tier, as in your sketch: Tier 1 at the top, the highest tier at the bottom, each row labelled \"TIER n\" on the left. This replaces the honeycomb row (removed).",
      "Within a row, each node sits under the average position of its prerequisites. Recursive Intelligence lands between Cognitive Compression and Parallel Thought, Quantum Fabrication straight under Autonomous Learning, and Synthetic Consciousness between those two. Nodes are kept apart, so connection lines don't cross and no line runs behind another node.",
      "Nodes with no prerequisite above them keep data order; tiers with no upgrades leave no empty row.",
      "Reusable: the layout is part of the research tree itself and reads only each upgrade's tier and prerequisites, so every future tree follows the same convention with no extra work.",
      "Because four tiers are taller than the AI Lab area, a tree is now first shown fitted to the screen: zoomed out just enough, never past 1×, and centred. It refits when the window is resized until you zoom or pan yourself, and reset_view() returns to it. The mouse wheel still zooms in to read small text.",
      "Settings (research_tree.gd, Tier layout group): column gap, row gap, label width, label text, colour and size, plus fit margin."
    ],
    files: [
      [
        "scripts/ui/research_tree.gd",
        "edited (tier layout, tier labels, fit-to-screen view; honeycomb removed)"
      ]
    ],
    tests: [
      "New test, 15 checks, all pass, with no engine errors. Rows are tiers 1–4 top to bottom, each upgrade in its tier's row, and Tier 2 in data order.",
      "Neural Expansion is centred over its branches, Recursive Intelligence exactly between its two prerequisites, Quantum Fabrication straight under Autonomous Learning, and Synthetic Consciousness between Recursive Intelligence and Quantum Fabrication.",
      "Zero overlapping nodes, zero crossing lines, zero lines through another node. When first shown the whole tree (Tier 4 included) is on screen, right of the tier labels, which are drawn on screen for every row.",
      "Reusable with other data: a test tree with tiers 1, 2 and 5 got three rows (no gaps). Children followed their parents' order, a parentless node went right, and again nothing overlapped or crossed.",
      "All Phase 7–8 tests pass. Six were updated for the new positions and the fitted starting view. The three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5) and click AI Lab: Tier 1 at the top down to Tier 4, labelled on the left, the whole tree on screen.",
      "Buy along a branch: the lines from bought upgrades turn green, and none of them cross. Scroll the wheel to zoom in for larger text."
    ]
  },
  {
    n: "92–98",
    date: "8 Dec 2026",
    title: "Tree B: Influence and Expansion (7 upgrades)",
    changed: [
      "Second research tree, in its own tab: Tree B, Influence and Expansion, the choice for expanding rapidly. It holds your table's 7 upgrades at your prices: Signal Resonance (8), Digital Echo (12), Distributed Presence (16), Persistent Imprint (22), Hyperconnectivity (30), Synthetic Ubiquity (40), Omnipresence (55). All values are editable in data/upgrades/upgrades.json.",
      "Branching layout (my proposal, editable in the data). Signal Resonance opens three branches: Digital Echo (economy), Distributed Presence (spread) and Persistent Imprint (retention). Distributed Presence leads to Hyperconnectivity and Persistent Imprint to Synthetic Ubiquity. Omnipresence needs Hyperconnectivity and Synthetic Ubiquity, so spread and retention converge. The tier layout places it automatically.",
      "Effects that work now: Influence growth (+15%, +35%) speeds growth inside the starting country. Propagation rate (+20%, +40%) speeds spread between countries. Passive Data from influence +15% raises only the influence-based Data income. Compute upkeep +20% applies to any Compute upkeep. Tree A's AI growth still boosts both growth and spread, and its Positive AI upgrade effects strengthens these benefits too.",
      "Stored and shown as \"(not active yet)\", same rule as Tree A: Influence decay −25%, Minimum retained influence +5 points and Global alert growth +15%. Influence doesn't decay yet and alert growth doesn't exist yet.",
      "New generic effect types: influence_growth, propagation and influence_data, with names in config/modifier_config.tres.",
      "Fix: a node whose name has one word too long for the hexagon (\"Hyperconnectivity\") now shrinks that name slightly instead of clipping it (min_font_size setting)."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "edited (Tree B's 7 upgrades)"
      ],
      [
        "scripts/simulation/player.gd",
        "edited (influence growth, propagation, influence Data effects)"
      ],
      [
        "scripts/simulation/modifier_config.gd",
        "edited"
      ],
      [
        "config/modifier_config.tres",
        "edited (new effect names, inactive effects)"
      ],
      [
        "scripts/ui/research_node.gd",
        "edited (long names shrink to fit)"
      ]
    ],
    tests: [
      "New test, 31 checks, all pass, with no engine errors. The data has 14 upgrades with no problems, and Tree B holds the table's 7 names, costs, category and branching prerequisites. Two tabs (Tree A, then Tree B), and Tree A still shows its 7.",
      "Tree B's tab: 7 nodes in tier rows 1–4, Omnipresence centred between its two prerequisites, lines matching the prerequisites, the whole tree on screen. \"Hyperconnectivity\" fits after shrinking. Effects read as in the table, with inactive ones marked, and Omnipresence's tooltip lists both missing prerequisites.",
      "Bought all 7 with real clicks through the panel, measuring each effect in the running simulation. Signal Resonance: the starting country grew exactly 1.15× its normal amount. Digital Echo: an hour's income was exactly 1 + 1.15 × the influence Data. Distributed Presence: a linked country gained exactly 1.2× the normal spread.",
      "Hyperconnectivity: propagation ×1.6, Compute upkeep ×1.2 (a test-only 5 Compute/h upkeep became 6). Omnipresence: growth exactly 1.5×. The three inactive effects were stored. With Tree A owned too, AI growth 1.275 and influence growth 1.55 (boosted) both apply.",
      "Devolved all 7 through the panel (Signal Resonance refused while its branches were owned). Refunds were 50% of each cost (27.5, 20, 15, 11, 8, 6, 4), every effect was gone, and the nodes were back to their start states.",
      "Phase 8 tests (Tree A, tier layout, Tree B) all pass. The Tree A test was updated to allow more trees in the data. The three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5) and click AI Lab: two tabs. Click Influence and Expansion: Signal Resonance (amber) at the top, the rest locked, tiers 1–4.",
      "Give yourself Data (DEBUG Resources), pick a starting country, then Buy Signal Resonance and Distributed Presence: influence grows and spreads faster. Devolve to get half back.",
      "Balance values: edit costs and percentages in data/upgrades/upgrades.json."
    ],
    note: "Second screenshot: shots/tree_b_start.png (Tree B at the start of a game)."
  },
  {
    n: "99–105",
    date: "8 Dec 2026",
    title: "Tree C: AI Integrity and Resilience (7 upgrades)",
    changed: [
      "Third research tree, in its own tab: Tree C, AI Integrity and Resilience. It holds your table's 7 upgrades at your prices: Memory Redundancy (8), Error Correction (12), Adaptive Architecture (18), Stability Matrix (22), Emergency Restoration (28), Digital Rebirth (38), Immutable Core (50). All values are editable in data/upgrades/upgrades.json.",
      "Branching layout (my proposal, editable). Memory Redundancy opens three branches: Error Correction (recovery), Adaptive Architecture (counter-AI defence) and Stability Matrix (stability). Error Correction leads to Emergency Restoration. Digital Rebirth needs Adaptive Architecture and Stability Matrix. Immutable Core needs Emergency Restoration and Digital Rebirth.",
      "Now working: Maximum Integrity. AI Integrity has a maximum like Compute does, 100 at the start (Start Max AI Integrity in config/player_config.tres). Memory Redundancy raises it by 10 and Immutable Core by 25, so Integrity can go above 100%. The resource bar shows Integrity as current / maximum, e.g. \"100% / 110%\", and lowering the maximum lowers Integrity with it.",
      "Now working: Passive Integrity recovery. Error Correction restores 0.2 Integrity every tick (simulated hour), up to the maximum, logged as \"Integrity recovery\". Pausing stops it. Nothing damages Integrity yet, so it only shows after lowering Integrity, e.g. with DEBUG Resources.",
      "Compute upkeep +20% (Immutable Core) uses the existing upkeep system.",
      "Stored and shown as \"(not active yet)\": Counter-AI debuff duration −15%, Instability from upgrades −20%, the cooldown-based Integrity recovery ability, and Digital Rebirth's one prevented defeat restoring 20 Integrity. Counter-AI measures, upgrade instability, abilities and defeat don't exist yet.",
      "New generic \"unlock\" effect type for things an upgrade unlocks rather than changes by a number (Emergency Restoration's ability). Its tooltip reads \"Unlocks: …\", and future systems check it with Modifiers.is_unlocked()."
    ],
    files: [
      [
        "data/upgrades/upgrades.json",
        "edited (Tree C's 7 upgrades)"
      ],
      [
        "scripts/simulation/player_state.gd",
        "edited (max_ai_integrity limit)"
      ],
      [
        "scripts/simulation/player_config.gd",
        "edited"
      ],
      [
        "config/player_config.tres",
        "edited (Start Max AI Integrity 100)"
      ],
      [
        "scripts/simulation/player.gd",
        "edited (Integrity recovery each tick)"
      ],
      [
        "scripts/simulation/modifier_manager.gd",
        "edited (unlock effects)"
      ],
      [
        "scripts/simulation/upgrade_definition.gd",
        "edited (unlock operation)"
      ],
      [
        "scripts/simulation/modifier_config.gd",
        "edited"
      ],
      [
        "config/modifier_config.tres",
        "edited (new effect names, inactive effects)"
      ],
      [
        "scripts/ui/research_node.gd",
        "edited (\"Unlocks:\" text)"
      ],
      [
        "scripts/ui/resource_bar_display.gd",
        "edited (Integrity shows its maximum)"
      ]
    ],
    tests: [
      "New test, 29 checks, all pass, with no engine errors. Tree C holds the table's 7 names, costs, category and branching prerequisites, in a third tab. A new game starts at Max Integrity 100, with the bar showing \"100% / 100%\".",
      "Tree layout: tier rows 1–4, Digital Rebirth and Immutable Core each centred between their two prerequisites, lines matching, the whole tree on screen. Effects read as in the table, including \"Unlocks: …\" and the four inactive ones.",
      "Bought all 7 with real clicks through the panel. Memory Redundancy: Max Integrity 110, the bar showing \"100% / 110%\", and Integrity able to reach 105 but capped at 110. Error Correction: Integrity 50 → 50.2 after one tick (logged \"Integrity recovery\"), 52.2 after 10 more, stopping at the maximum (109.9 → 110), and no recovery while paused.",
      "The inactive effects were stored (×0.85, ×0.8, 20). Emergency Restoration unlocked the ability flag. Immutable Core gave Max Integrity 135 and Compute upkeep ×1.2.",
      "Devolved all 7 newest-first (Memory Redundancy refused while its branches were owned). Devolving Immutable Core lowered Integrity from 135 to the new maximum 110, and devolving Emergency Restoration locked the ability again. Refunds were 50% of each cost (25, 19, 14, 11, 9, 6, 4). Everything returned to start, and without Error Correction there was no recovery.",
      "Phase 8 tests (Trees A, B, C and the tier layout) all pass. The Tree B test was updated to allow more trees. The three permanent tests pass."
    ],
    verify: [
      "In the open editor, click Reload on the files-changed prompt, then press Play (F5): the resource bar shows AI Integrity \"100% / 100%\". Click AI Lab, then the AI Integrity and Resilience tab.",
      "Give yourself Data (DEBUG Resources) and Buy Memory Redundancy: Integrity shows \"100% / 110%\". Buy Error Correction, set AI Integrity to 50 in DEBUG Resources, and start the clock: it climbs 0.2 per hour.",
      "Devolve to get half back; Integrity's maximum drops back."
    ],
    note: "Second screenshot: shots/tree_c_start.png (Tree C at the start of a game)."
  }
]);
