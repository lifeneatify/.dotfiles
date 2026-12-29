// Surfingkeys settings, deployed to ~/.surfingkeys.js by chezmoi.
//
// Brave / Chromium setup:
//   1. Open brave://extensions and enable "Allow access to file URLs" for Surfingkeys.
//   2. Open the Surfingkeys options page (;e) and set "Load settings from" to
//        file:///Users/<you>/.surfingkeys.js
//      (or <native> once the native messaging host is installed).
//   3. Reload open tabs to pick up edits.

// --- Behaviour & UI ---------------------------------------------------------

settings.smoothScroll = true;
settings.scrollStepSize = 90;
settings.scrollFallback = true; // keep scrolling the page inside nested scroll areas
settings.hintAlign = "left";
settings.omnibarPosition = "bottom";
settings.newTabPosition = "right"; // open new tabs next to the current one
settings.focusAfterClosed = "left";
settings.tabsThreshold = 20; // use omnibar when a lot of tabs are open
settings.showTabIndices = true;
settings.defaultSearchEngine = "g";
settings.smartCase = true;
settings.aceKeybindings = "vim";
settings.enableEmojiInsertion = false;

// Minimal monochrome theme that follows the system light/dark appearance.
// Hints live in a shadow DOM and are styled separately with api.Hints.style(...)
// below because the page does not inherit the theme variables.
settings.theme = `
:root {
    --sk-bg: #ffffff;
    --sk-fg: #000000;
    --sk-border: #e8e8e8;
    --sk-shadow: 0 1px 3px rgba(0, 0, 0, 0.05);
    --sk-input-border: #cccccc;
    --sk-url: #444444;
    --sk-annotation: #666666;
    --sk-muted: #767676;
    --sk-highlight-bg: #f5f5f5;
    --sk-row-odd: #ffffff;
    --sk-row-even: #fbfbfb;
    --sk-row-focused: #f0f0f0;
    --sk-row-border: #eeeeee;
    --sk-accent: #000000;
    --sk-status-bg: #000000;
    --sk-status-fg: #ffffff;
}
@media (prefers-color-scheme: dark) {
    :root {
        --sk-bg: #191919;
        --sk-fg: #f2f2f2;
        --sk-border: #333333;
        --sk-shadow: 0 1px 3px rgba(0, 0, 0, 0.4);
        --sk-input-border: #444444;
        --sk-url: #b3b3b3;
        --sk-annotation: #9e9e9e;
        --sk-muted: #8c8c8c;
        --sk-highlight-bg: #2a2a2a;
        --sk-row-odd: #191919;
        --sk-row-even: #1e1e1e;
        --sk-row-focused: #2a2a2a;
        --sk-row-border: #2a2a2a;
        --sk-accent: #f2f2f2;
        --sk-status-bg: #f2f2f2;
        --sk-status-fg: #111111;
    }
}
.sk_theme {
    font-family: 'SF Mono', Monaco, 'Cascadia Code', 'Roboto Mono', Consolas, 'Courier New', monospace;
    font-size: 11pt;
    font-weight: 400;
    background: var(--sk-bg);
    color: var(--sk-fg);
    border: 1px solid var(--sk-border);
    box-shadow: var(--sk-shadow);
}
#sk_omnibar.sk_theme {
    box-shadow: var(--sk-shadow);
}
.sk_theme tbody {
    color: var(--sk-fg);
    background: var(--sk-bg);
}
.sk_theme kbd {
    background: var(--sk-highlight-bg);
    color: var(--sk-fg);
    border-color: var(--sk-border);
}
.sk_theme .prompt, .sk_theme .resultPage {
    color: var(--sk-muted);
}
.sk_theme .feature_name {
    color: var(--sk-annotation);
}
.sk_theme .separator {
    color: var(--sk-muted);
}
.sk_theme .omnibar_folder {
    color: var(--sk-annotation);
}
.sk_theme .frame {
    background: rgba(128, 128, 128, 0.35);
}
.sk_theme input {
    color: var(--sk-fg);
    background: var(--sk-bg);
    border: 1px solid var(--sk-input-border);
    padding: 8px 12px;
    font-size: 11pt;
}
.sk_theme input:focus {
    border-color: var(--sk-accent);
    outline: none;
}
.sk_theme .url {
    color: var(--sk-url);
}
.sk_theme #sk_omnibarSearchResult li div.url {
    font-weight: 500;
}
.sk_theme .annotation {
    color: var(--sk-annotation);
    font-size: 10pt;
    font-style: normal;
}
.sk_theme .omnibar_highlight {
    color: var(--sk-fg);
    background: var(--sk-highlight-bg);
    font-weight: 600;
}
.sk_theme .omnibar_timestamp {
    color: var(--sk-muted);
    font-size: 9pt;
}
.sk_theme .omnibar_visitcount {
    color: var(--sk-annotation);
    font-size: 9pt;
}
.sk_theme #sk_omnibarSearchResult ul li:nth-child(odd) {
    background: var(--sk-row-odd);
}
.sk_theme #sk_omnibarSearchResult ul li:nth-child(even) {
    background: var(--sk-row-even);
}
.sk_theme #sk_omnibarSearchResult ul li.focused {
    background: var(--sk-row-focused);
    box-shadow: inset 3px 0 0 var(--sk-accent);
}
.sk_theme #sk_omnibarSearchResult > ul > li.window {
    border-color: var(--sk-row-border);
}
.sk_theme #sk_omnibarSearchResult > ul > li.window.focused {
    border-color: var(--sk-accent);
}
.sk_theme #sk_omnibarSearchResult ul li {
    padding: 10px 15px;
    border-bottom: 1px solid var(--sk-row-border);
}
#sk_omnibarSearchResult.llmChat>h4 {
    background-color: var(--sk-highlight-bg);
    color: var(--sk-fg);
    border: 1px solid var(--sk-border);
}
#sk_omnibarSearchResult.llmChat>ul>li.role-confirm {
    border-left-color: var(--sk-accent);
}
#sk_status {
    font-size: 12pt;
    font-weight: 400;
    background: var(--sk-status-bg);
    color: var(--sk-status-fg);
    border: none;
    padding: 8px 15px;
}
#sk_find {
    font-size: 12pt;
    font-weight: 400;
    background: transparent;
    color: var(--sk-status-fg);
    border: none;
    outline: none;
    padding: 0;
}
#sk_keystroke {
    background: var(--sk-status-bg);
    color: var(--sk-status-fg);
}
#sk_banner {
    background: var(--sk-bg);
    color: var(--sk-fg);
    border-color: var(--sk-border);
}
.expandRichHints span.annotation {
    color: var(--sk-status-fg);
    opacity: 0.75;
}
.expandRichHints kbd>.candidates {
    color: var(--sk-fg);
}
#sk_bubble {
    background: var(--sk-bg);
    color: var(--sk-fg);
    border-color: var(--sk-border);
}
#sk_bubble * {
    color: var(--sk-fg) !important;
}
div.sk_arrow[dir=down]>div:nth-of-type(1) {
    border-top-color: var(--sk-border);
}
div.sk_arrow[dir=up]>div:nth-of-type(1) {
    border-bottom-color: var(--sk-border);
}
div.sk_arrow[dir=down]>div:nth-of-type(2) {
    border-top-color: var(--sk-bg);
}
div.sk_arrow[dir=up]>div:nth-of-type(2) {
    border-bottom-color: var(--sk-bg);
}
`;

// Hints live in a shadow DOM on the page, so they need api.Hints.style(...)
// instead of settings.theme; the page does not inherit the theme variables.
var hintCss = `div {
    background: #000000;
    color: #ffffff;
    border: 1px solid #000000;
    box-shadow: 0 1px 3px rgba(0, 0, 0, 0.25);
}
div.hint-scrollable {
    background: #333333;
    color: #ffffff;
}
@media (prefers-color-scheme: dark) {
    div {
        background: #f2f2f2;
        color: #111111;
        border-color: #f2f2f2;
        box-shadow: 0 1px 3px rgba(0, 0, 0, 0.5);
    }
    div.hint-scrollable {
        background: #d0d0d0;
        color: #111111;
    }
}
`;
api.Hints.style(hintCss);
api.Hints.style(hintCss, "text");

// Sites whose own single-key shortcuts should win (Gmail, YouTube, YouTube Music).
// They start in lurk mode: native shortcuts work immediately, Ctrl-i activates
// Surfingkeys for the tab, and Esc returns to lurk mode.
// Use settings.blocklistPattern instead to disable Surfingkeys there entirely.
settings.lurkingPattern =
    /^https?:\/\/(mail\.google\.com\/|(www\.|m\.|music\.)?youtube\.com\/)/i;
api.lmap("<Ctrl-i>", "<Alt-i>"); // replaces Alt-i as the lurk-mode activation key

// --- Vim-style navigation ----------------------------------------------------

// Defaults are E/R for tabs and S/D for history; H/J/K/L also switch tabs
// without removing the defaults. History back/forward stay on S/D.
// Preserve the built-in H (TabURLs omnibar) and L (regional hints) on gH/gL
// before overriding them with tab switching.
api.map("gH", "H");
api.map("gL", "L");
api.map("H", "E"); // previous tab
api.map("L", "R"); // next tab
api.map("J", "E"); // previous tab
api.map("K", "R"); // next tab

// Ctrl-n / Ctrl-p in omnibar, matching Vim completion menus.
api.cmap("<Ctrl-n>", "<Tab>");
api.cmap("<Ctrl-p>", "<Shift-Tab>");

// --- Search aliases ----------------------------------------------------------

// Built-ins already cover:
//   g Google, b Baidu, d DuckDuckGo, w Bing, e Wikipedia,
//   s Stack Overflow, h GitHub, y YouTube.
api.addSearchAlias(
    "mdn",
    "MDN",
    "https://developer.mozilla.org/en-US/search?q="
);
api.addSearchAlias("npm", "npm", "https://www.npmjs.com/search?q=");

// --- Quick sites (`,` leader) ------------------------------------------------
// Lowercase opens in a new tab (`:open!`); uppercase opens in the current tab
// (`:open`). Normal-mode `,` is free in Surfingkeys, so this does not conflict
// with built-in `;` mappings.
function addSite(key, name, url) {
    var upper = key.charAt(0).toUpperCase() + key.slice(1);
    api.mapkey("," + key, "#8Open " + name + " (new tab)", function () {
        api.tabOpenLink(url);
    });
    api.mapkey("," + upper, "#8Open " + name + " (current tab)", function () {
        // Update through background so it works from any frame; window.location.href
        // could navigate only the focused iframe when Surfingkeys runs in a subframe.
        api.RUNTIME("openLink", { tab: {}, url: url });
    });
}

addSite("cf", "Cloudflare", "https://dash.cloudflare.com/login");
addSite("cl", "Cloudflare", "https://dash.cloudflare.com/login");
addSite("do", "DigitalOcean", "https://cloud.digitalocean.com/projects/");
addSite("fa", "Facebook Analytics", "https://www.facebook.com/analytics/");
addSite("fb", "Facebook", "https://www.facebook.com");
addSite(
    "ga",
    "Google Analytics",
    "https://analytics.google.com/analytics/web/#/"
);
addSite("gh", "GitHub", "https://github.com/");
addSite("gi", "Gist", "https://gist.github.com/");
addSite("gm", "Gmail", "https://mail.google.com/mail/#index");
addSite("nc", "NicoNico", "https://www.nicovideo.jp");
addSite("rd", "Reddit", "https://www.reddit.com");
addSite("sc", "Search Console", "https://search.google.com/search-console");
addSite("sm", "Semrush", "https://semrush.com");
addSite("tw", "Twitter", "https://x.com");
addSite("v2", "V2EX", "https://v2ex.com");
addSite("vt", "VirusTotal", "https://virustotal.com");
addSite("yn", "Yahoo! News Japan", "https://news.yahoo.co.jp");
addSite("yt", "YouTube", "https://www.youtube.com");

// --- Yank helpers ------------------------------------------------------------
// Register page-level yanks only in the top frame. The settings snippet runs in
// every frame, and in a child frame document.title/querySelectorAll would read
// the iframe's document instead of the page.

if (window === top) {
    api.mapkey("yM", "#7Copy page title and URL as Markdown link", function () {
        var title = document.title.replace(/([\\\[\]])/g, "\\$1");
        var url = window.location.href.replace(/[()]/g, function (ch) {
            return ch === "(" ? "%28" : "%29";
        });
        api.Clipboard.write("[" + title + "](" + url + ")");
    });

    api.mapkey("yL", "#7Copy all links on page", function () {
        var links = Array.from(document.querySelectorAll("a[href]"))
            .map(function (a) {
                return a.href;
            })
            .filter(function (href) {
                return /^https?:\/\//i.test(href);
            });
        api.Clipboard.write(Array.from(new Set(links)).join("\n"));
    });
}
